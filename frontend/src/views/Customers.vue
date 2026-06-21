<template>
  <div>
    <div class="toolbar">
      <el-button type="primary" @click="openDialog()">新增客户</el-button>
      <el-input v-model="search" placeholder="搜索姓名/电话" clearable style="width: 220px; margin-left: 12px;" @keyup.enter="load" />
    </div>
    <el-table :data="list" size="small" border>
      <el-table-column prop="name" label="姓名" width="120" />
      <el-table-column prop="phone" label="电话" width="130" />
      <el-table-column prop="address" label="地址" />
      <el-table-column prop="email" label="邮箱" width="160" />
      <el-table-column prop="remark" label="备注" />
      <el-table-column label="操作" width="220">
        <template #default="{ row }">
          <el-button size="small" text @click="viewContracts(row)">历史协议</el-button>
          <el-button size="small" text @click="openDialog(row)">编辑</el-button>
          <el-button size="small" text type="danger" @click="remove(row.id)">删除</el-button>
        </template>
      </el-table-column>
    </el-table>

    <el-dialog v-model="dialogVisible" :title="form.id ? '编辑客户' : '新增客户'" width="520px">
      <el-form :model="form" label-width="80px">
        <el-form-item label="姓名"><el-input v-model="form.name" /></el-form-item>
        <el-form-item label="电话"><el-input v-model="form.phone" /></el-form-item>
        <el-form-item label="地址"><el-input v-model="form.address" /></el-form-item>
        <el-form-item label="邮箱"><el-input v-model="form.email" /></el-form-item>
        <el-form-item label="备注"><el-input v-model="form.remark" type="textarea" :rows="2" /></el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" @click="submit">保存</el-button>
      </template>
    </el-dialog>

    <el-dialog v-model="contractsDialogVisible" :title="currentCustomer?.name + ' - 历史协议'" width="800px">
      <el-table :data="customerContracts" size="small" border>
        <el-table-column prop="id" label="协议编号" width="90" />
        <el-table-column prop="order_type" label="类型" width="90">
          <template #default="{ row }">
            <el-tag :type="row.order_type === 'boarding' ? 'success' : 'primary'" size="small">
              {{ row.order_type === 'boarding' ? '寄养' : '训练' }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="order_id" label="关联订单" width="100" />
        <el-table-column prop="pet.name" label="宠物" width="100" />
        <el-table-column prop="status" label="状态" width="90">
          <template #default="{ row }">
            <el-tag :type="row.status === 'signed' ? 'success' : 'warning'" size="small">
              {{ row.status === 'signed' ? '已签署' : '待签署' }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="signed_by" label="签署人" width="100" />
        <el-table-column prop="signed_at" label="签署时间" width="160">
          <template #default="{ row }">{{ fmtDate(row.signed_at) }}</template>
        </el-table-column>
        <el-table-column prop="created_at" label="创建时间" width="160">
          <template #default="{ row }">{{ fmtDate(row.created_at) }}</template>
        </el-table-column>
        <el-table-column label="操作" width="100">
          <template #default="{ row }">
            <el-button size="small" text @click="viewContract(row)">查看</el-button>
          </template>
        </el-table-column>
      </el-table>
      <template #footer>
        <el-button @click="contractsDialogVisible = false">关闭</el-button>
      </template>
    </el-dialog>

    <ContractDialog v-model="contractDialogVisible" :contract-id="currentContractId" @signed="onContractSigned" />
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { listCustomers, createCustomer, updateCustomer, deleteCustomer } from '../api/customer.js'
import { listContracts } from '../api/contract.js'
import ContractDialog from '../components/ContractDialog.vue'

const list = ref([])
const search = ref('')
const dialogVisible = ref(false)
const form = ref({})
const contractsDialogVisible = ref(false)
const contractDialogVisible = ref(false)
const currentCustomer = ref(null)
const customerContracts = ref([])
const currentContractId = ref(null)

function fmtDate(d) {
  if (!d) return '-'
  return d.split('T').join(' ')
}

async function load() {
  list.value = await listCustomers({ q: search.value })
}

function openDialog(row = null) {
  form.value = row ? { ...row } : {}
  dialogVisible.value = true
}

async function submit() {
  const data = { ...form.value }
  if (data.id) {
    await updateCustomer(data.id, data)
  } else {
    await createCustomer(data)
  }
  dialogVisible.value = false
  await load()
}

async function remove(id) {
  await ElMessageBox.confirm('确认删除该客户？', '提示', { type: 'warning' })
  await deleteCustomer(id)
  await load()
}

async function viewContracts(row) {
  currentCustomer.value = row
  customerContracts.value = await listContracts({ customer_id: row.id })
  contractsDialogVisible.value = true
}

function viewContract(row) {
  currentContractId.value = row.id
  contractDialogVisible.value = true
}

function onContractSigned() {
  if (currentCustomer.value) {
    viewContracts(currentCustomer.value)
  }
}

onMounted(load)
</script>

<style scoped>
.toolbar { margin-bottom: 12px; }
</style>
