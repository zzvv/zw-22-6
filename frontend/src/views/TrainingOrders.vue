<template>
  <div>
    <div class="toolbar">
      <el-button type="primary" @click="openDialog()">新建订单</el-button>
      <el-select v-model="filterStatus" placeholder="状态" clearable style="width: 120px; margin-left: 12px;">
        <el-option label="进行中" value="active" />
        <el-option label="已完成" value="completed" />
      </el-select>
      <el-select v-model="filterContract" placeholder="协议状态" clearable style="width: 120px; margin-left: 12px;">
        <el-option label="已签署" value="signed" />
        <el-option label="待签署" value="pending" />
        <el-option label="无协议" value="none" />
      </el-select>
    </div>

    <el-alert v-if="pendingCount > 0" :title="`有 ${pendingCount} 笔训练订单协议待签署，请及时处理！`" type="warning" :closable="false" style="margin-bottom: 12px;" show-icon />

    <el-table :data="filteredList" size="small" border>
      <el-table-column prop="pet.name" label="宠物" width="100" />
      <el-table-column prop="course.name" label="课程" width="140" />
      <el-table-column prop="trainer.name" label="教练" width="100" />
      <el-table-column prop="total_sessions" label="总课时" width="90" />
      <el-table-column prop="used_sessions" label="已用课时" width="90" />
      <el-table-column prop="amount" label="金额" width="100" />
      <el-table-column prop="status" label="状态" width="90">
        <template #default="{ row }">
          <el-tag :type="row.status === 'active' ? 'primary' : 'success'" size="small">{{ row.status === 'active' ? '进行中' : '已完成' }}</el-tag>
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
          <el-button size="small" text @click="openDialog(row)">编辑</el-button>
          <el-button size="small" text type="danger" @click="remove(row.id)">删除</el-button>
        </template>
      </el-table-column>
    </el-table>

    <el-dialog v-model="dialogVisible" :title="form.id ? '编辑订单' : '新建订单'" width="520px">
      <el-form :model="form" label-width="90px">
        <el-form-item label="宠物">
          <el-select v-model="form.pet_id" filterable style="width: 100%">
            <el-option v-for="p in pets" :key="p.id" :label="p.name + ' - ' + p.owner?.name" :value="p.id" />
          </el-select>
        </el-form-item>
        <el-form-item label="课程">
          <el-select v-model="form.course_id" filterable style="width: 100%" @change="onCourseChange">
            <el-option v-for="c in courses" :key="c.id" :label="c.name" :value="c.id" />
          </el-select>
        </el-form-item>
        <el-form-item label="教练">
          <el-select v-model="form.trainer_id" filterable style="width: 100%">
            <el-option v-for="s in trainers" :key="s.id" :label="s.name" :value="s.id" />
          </el-select>
        </el-form-item>
        <el-form-item label="课时数"><el-input-number v-model="form.total_sessions" :min="1" style="width: 100%" /></el-form-item>
        <el-form-item label="金额"><el-input-number v-model="form.amount" :min="0" :precision="2" style="width: 100%" /></el-form-item>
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
import { listTrainingOrders, createTrainingOrder, updateTrainingOrder, deleteTrainingOrder } from '../api/trainingOrder.js'
import { listPets } from '../api/pet.js'
import { listTrainingCourses } from '../api/trainingCourse.js'
import { listStaff } from '../api/staff.js'
import { getContractsByOrder, createContract, listContractTemplates } from '../api/contract.js'
import ContractDialog from '../components/ContractDialog.vue'

const list = ref([])
const pets = ref([])
const courses = ref([])
const staff = ref([])
const filterStatus = ref('')
const filterContract = ref('')
const dialogVisible = ref(false)
const form = ref({})
const contractsMap = ref({})
const contractDialogVisible = ref(false)
const currentContractId = ref(null)

const trainers = computed(() => staff.value.filter(s => s.role === 'trainer'))

const filteredList = computed(() => {
  let result = list.value
  if (filterStatus.value) {
    result = result.filter(o => o.status === filterStatus.value)
  }
  if (filterContract.value) {
    result = result.filter(o => {
      const status = getContractStatus(o.id)
      if (filterContract.value === 'none') return !status
      return status === filterContract.value
    })
  }
  return result
})

const pendingCount = computed(() => {
  return list.value.filter(o => getContractStatus(o.id) === 'pending').length
})

function onCourseChange(cid) {
  const c = courses.value.find(x => x.id === cid)
  if (c) {
    form.value.total_sessions = c.session_count
    form.value.amount = c.price
  }
}

function getContractStatus(orderId) {
  const contracts = contractsMap.value[orderId]
  if (!contracts || contracts.length === 0) return null
  return contracts[0].status
}

async function loadContractsForList() {
  const map = {}
  for (const o of list.value) {
    try {
      const contracts = await getContractsByOrder('training', o.id)
      map[o.id] = contracts
    } catch (e) {
      map[o.id] = []
    }
  }
  contractsMap.value = map
}

async function load() {
  list.value = await listTrainingOrders()
  pets.value = await listPets()
  courses.value = await listTrainingCourses()
  staff.value = await listStaff()
  await loadContractsForList()
}

function openDialog(row = null) {
  form.value = row ? { ...row } : { total_sessions: 1, amount: 0 }
  dialogVisible.value = true
}

async function submit() {
  const data = { ...form.value }
  const isNew = !data.id
  let actionChoice = null

  if (isNew) {
    try {
      await ElMessageBox.confirm(
        '⚠️ 免责协议尚未签署！\n\n' +
        '【立即签署】将执行：\n' +
        '  1. 创建训练订单\n' +
        '  2. 立即打开协议签署页面，请客户签字确认\n\n' +
        '【稍后签署】将执行：\n' +
        '  1. 创建训练订单\n' +
        '  2. 协议状态标记为待签署，请务必在上课前完成签署\n\n' +
        '【关闭】将取消本次操作，不创建任何记录\n\n' +
        '⚠️ 未签署免责协议的训练存在法律风险，请谨慎选择！',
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
        ElMessage.info('已取消，未创建订单')
        return
      }
      if (action === 'cancel') {
        actionChoice = 'sign-later'
      } else {
        return
      }
    }
  }

  let newOrder = null
  if (data.id) {
    await updateTrainingOrder(data.id, data)
  } else {
    newOrder = await createTrainingOrder(data)
  }
  dialogVisible.value = false
  await load()
  
  if (isNew && newOrder) {
    ElMessage.success('创建成功')
    setTimeout(async () => {
      const contracts = await getContractsByOrder('training', newOrder.id)
      if (contracts.length > 0 && contracts[0].status === 'pending') {
        if (actionChoice === 'sign-now') {
          currentContractId.value = contracts[0].id
          contractDialogVisible.value = true
        } else {
          ElMessage.warning('请在上课前尽快完成协议签署，可点击「查看协议」按钮进行签署')
        }
      }
    }, 500)
  }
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
  const templates = await listContractTemplates({ type: 'training', is_active: true })
  if (templates.length === 0) {
    ElMessage.warning('请先创建训练协议模板')
    return
  }
  const template = templates[0]
  const pet = pets.value.find(p => p.id === row.pet_id)
  const contract = await createContract({
    template_id: template.id,
    customer_id: pet?.owner_id,
    pet_id: row.pet_id,
    order_type: 'training',
    order_id: row.id,
    contract_content: template.content
  })
  currentContractId.value = contract.id
  contractDialogVisible.value = true
  await loadContractsForList()
}

async function remove(id) {
  await ElMessageBox.confirm('确认删除该订单？', '提示', { type: 'warning' })
  await deleteTrainingOrder(id)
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
