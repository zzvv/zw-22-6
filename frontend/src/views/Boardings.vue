<template>
  <div>
    <div class="toolbar">
      <el-button type="primary" @click="openDialog()">登记入住</el-button>
      <el-select v-model="filterStatus" placeholder="状态" clearable style="width: 120px; margin-left: 12px;">
        <el-option label="入住中" value="checked_in" />
        <el-option label="已退房" value="checked_out" />
      </el-select>
      <el-select v-model="filterContract" placeholder="协议状态" clearable style="width: 120px; margin-left: 12px;">
        <el-option label="已签署" value="signed" />
        <el-option label="待签署" value="pending" />
        <el-option label="无协议" value="none" />
      </el-select>
    </div>

    <el-alert v-if="pendingCount > 0" :title="`有 ${pendingCount} 笔寄养订单协议待签署，请及时处理！`" type="warning" :closable="false" style="margin-bottom: 12px;" show-icon />

    <el-table :data="filteredList" size="small" border>
      <el-table-column prop="pet.name" label="宠物" width="100" />
      <el-table-column prop="pet.owner.name" label="主人" width="100" />
      <el-table-column prop="kennel.code" label="笼位" width="100" />
      <el-table-column prop="check_in" label="入住时间" width="160">
        <template #default="{ row }">{{ fmtDate(row.check_in) }}</template>
      </el-table-column>
      <el-table-column prop="check_out" label="退房时间" width="160">
        <template #default="{ row }">{{ fmtDate(row.check_out) }}</template>
      </el-table-column>
      <el-table-column prop="daily_fee" label="日费" width="100" />
      <el-table-column prop="total_fee" label="总费" width="100" />
      <el-table-column prop="status" label="状态" width="90">
        <template #default="{ row }">
          <el-tag :type="row.status === 'checked_in' ? 'success' : 'info'" size="small">{{ row.status === 'checked_in' ? '入住中' : '已退房' }}</el-tag>
        </template>
      </el-table-column>
      <el-table-column label="协议状态" width="100">
        <template #default="{ row }">
          <el-tag v-if="getContractStatus(row.id) === 'signed'" type="success" size="small">已签署</el-tag>
          <el-tag v-else-if="getContractStatus(row.id) === 'pending'" type="warning" size="small">待签署</el-tag>
          <el-tag v-else type="info" size="small">无协议</el-tag>
        </template>
      </el-table-column>
      <el-table-column label="操作" width="220">
        <template #default="{ row }">
          <el-button size="small" text @click="viewContract(row)">
            {{ getContractStatus(row.id) ? '查看协议' : '生成协议' }}
          </el-button>
          <el-button size="small" text v-if="row.status === 'checked_in'" @click="checkout(row.id)">退房结算</el-button>
          <el-button size="small" text type="danger" @click="remove(row.id)">删除</el-button>
        </template>
      </el-table-column>
    </el-table>

    <el-dialog v-model="dialogVisible" title="登记入住" width="520px">
      <el-form :model="form" label-width="90px">
        <el-form-item label="宠物">
          <el-select v-model="form.pet_id" filterable style="width: 100%">
            <el-option v-for="p in pets" :key="p.id" :label="p.name + ' - ' + p.owner?.name" :value="p.id" />
          </el-select>
        </el-form-item>
        <el-form-item label="笼位">
          <el-select v-model="form.kennel_id" filterable style="width: 100%">
            <el-option v-for="k in availableKennels" :key="k.id" :label="k.code + ' - ' + sizeText(k.size)" :value="k.id" />
          </el-select>
        </el-form-item>
        <el-form-item label="入住时间">
          <el-date-picker v-model="form.check_in" type="datetime" value-format="YYYY-MM-DDTHH:mm:ss" style="width: 100%" />
        </el-form-item>
        <el-form-item label="预计退房">
          <el-date-picker v-model="form.check_out" type="datetime" value-format="YYYY-MM-DDTHH:mm:ss" style="width: 100%" />
        </el-form-item>
        <el-form-item label="日费"><el-input-number v-model="form.daily_fee" :min="0" :precision="2" style="width: 100%" /></el-form-item>
        <el-form-item label="备注"><el-input v-model="form.remark" type="textarea" :rows="2" /></el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" @click="submit">保存</el-button>
      </template>
    </el-dialog>

    <ContractDialog v-model="contractDialogVisible" :contract-id="currentContractId" @signed="onContractSigned" />
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { listBoardings, createBoarding, checkoutBoarding, deleteBoarding } from '../api/boarding.js'
import { listPets } from '../api/pet.js'
import { listKennels } from '../api/kennel.js'
import { getContractsByOrder, createContract, listContractTemplates } from '../api/contract.js'
import ContractDialog from '../components/ContractDialog.vue'

const list = ref([])
const pets = ref([])
const kennels = ref([])
const filterStatus = ref('')
const filterContract = ref('')
const dialogVisible = ref(false)
const form = ref({})
const contractsMap = ref({})
const contractDialogVisible = ref(false)
const currentContractId = ref(null)

const filteredList = computed(() => {
  let result = list.value
  if (filterStatus.value) {
    result = result.filter(b => b.status === filterStatus.value)
  }
  if (filterContract.value) {
    result = result.filter(b => {
      const status = getContractStatus(b.id)
      if (filterContract.value === 'none') return !status
      return status === filterContract.value
    })
  }
  return result
})

const pendingCount = computed(() => {
  return list.value.filter(b => getContractStatus(b.id) === 'pending').length
})

const availableKennels = computed(() => kennels.value.filter(k => k.status === 'available'))

function sizeText(s) {
  const map = { small: '小型', medium: '中型', large: '大型' }
  return map[s] || s
}

function fmtDate(d) {
  if (!d) return '-'
  return d.split('T').join(' ')
}

function getContractStatus(boardingId) {
  const contracts = contractsMap.value[boardingId]
  if (!contracts || contracts.length === 0) return null
  return contracts[0].status
}

async function loadContractsForList() {
  const map = {}
  for (const b of list.value) {
    try {
      const contracts = await getContractsByOrder('boarding', b.id)
      map[b.id] = contracts
    } catch (e) {
      map[b.id] = []
    }
  }
  contractsMap.value = map
}

async function load() {
  list.value = await listBoardings()
  pets.value = await listPets()
  kennels.value = await listKennels()
  await loadContractsForList()
}

function openDialog() {
  form.value = { check_in: new Date().toISOString().slice(0, 19), daily_fee: 0 }
  dialogVisible.value = true
}

async function submit() {
  let actionChoice = null
  try {
    await ElMessageBox.confirm(
      '⚠️ 免责协议尚未签署！\n\n' +
      '【立即签署】将执行：\n' +
      '  1. 创建寄养入住记录\n' +
      '  2. 立即打开协议签署页面，请客户签字确认\n\n' +
      '【稍后签署】将执行：\n' +
      '  1. 创建寄养入住记录\n' +
      '  2. 协议状态标记为待签署，请务必在入住前完成签署\n\n' +
      '【关闭】将取消本次登记，不创建任何记录\n\n' +
      '⚠️ 未签署免责协议的寄养存在法律风险，请谨慎选择！',
      '协议签署风险确认',
      {
        confirmButtonText: '确认并立即签署',
        cancelButtonText: '确认稍后签署',
        distinguishCancelAndClose: true,
        type: 'warning'
      }
    )
    actionChoice = 'sign-now'
  } catch (action) {
    if (action === 'close') {
      ElMessage.info('已取消登记，未创建入住记录')
      return
    }
    if (action === 'cancel') {
      actionChoice = 'sign-later'
    } else {
      return
    }
  }

  const newBoarding = await createBoarding(form.value)
  dialogVisible.value = false
  await load()
  ElMessage.success('登记成功')

  setTimeout(async () => {
    const contracts = await getContractsByOrder('boarding', newBoarding.id)
    if (contracts.length > 0 && contracts[0].status === 'pending') {
      if (actionChoice === 'sign-now') {
        currentContractId.value = contracts[0].id
        contractDialogVisible.value = true
      } else {
        ElMessage.warning('请在入住前尽快完成协议签署，可点击「查看协议」按钮进行签署')
      }
    }
  }, 500)
}

async function viewContract(row) {
  const contracts = contractsMap.value[row.id] || []
  if (contracts.length > 0) {
    currentContractId.value = contracts[0].id
    contractDialogVisible.value = true
  } else {
    await generateContract(row)
  }
}

async function generateContract(row) {
  const templates = await listContractTemplates({ type: 'boarding', is_active: true })
  if (templates.length === 0) {
    ElMessage.warning('请先创建寄养协议模板')
    return
  }
  const template = templates[0]
  const pet = pets.value.find(p => p.id === row.pet_id)
  const contract = await createContract({
    template_id: template.id,
    customer_id: pet?.owner_id,
    pet_id: row.pet_id,
    order_type: 'boarding',
    order_id: row.id,
    contract_content: template.content
  })
  currentContractId.value = contract.id
  contractDialogVisible.value = true
  await loadContractsForList()
}

async function checkout(id) {
  const status = getContractStatus(id)
  if (status !== 'signed') {
    try {
      await ElMessageBox.confirm('该寄养订单协议尚未签署，是否先签署协议？', '提示', {
        confirmButtonText: '去签署',
        cancelButtonText: '仍要退房',
        type: 'warning'
      })
      const row = list.value.find(b => b.id === id)
      if (row) {
        await viewContract(row)
      }
      return
    } catch {
    }
  }
  await ElMessageBox.confirm('确认退房结算？', '提示', { type: 'warning' })
  await checkoutBoarding(id)
  await load()
}

async function remove(id) {
  await ElMessageBox.confirm('确认删除该寄养记录？', '提示', { type: 'warning' })
  await deleteBoarding(id)
  await load()
}

function onContractSigned() {
  loadContractsForList()
}

onMounted(load)
</script>

<style scoped>
.toolbar { margin-bottom: 12px; }
</style>
