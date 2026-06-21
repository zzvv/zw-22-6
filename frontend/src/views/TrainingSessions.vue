<template>
  <div>
    <div class="toolbar">
      <el-button type="primary" @click="openDialog()">新增课时</el-button>
      <el-select v-model="filterOrder" placeholder="订单筛选" clearable filterable style="width: 220px; margin-left: 12px;">
        <el-option v-for="o in orders" :key="o.id" :label="o.pet?.name + ' - ' + o.course?.name" :value="o.id" />
      </el-select>
    </div>
    <el-table :data="filteredList" size="small" border>
      <el-table-column prop="order.pet.name" label="宠物" width="100" />
      <el-table-column prop="order.course.name" label="课程" width="140" />
      <el-table-column prop="trainer.name" label="教练" width="100" />
      <el-table-column prop="session_date" label="上课时间" width="160">
        <template #default="{ row }">{{ fmtDate(row.session_date) }}</template>
      </el-table-column>
      <el-table-column prop="duration_minutes" label="时长" width="80" />
      <el-table-column prop="content" label="内容" />
      <el-table-column prop="effect" label="效果" />
      <el-table-column label="协议状态" width="100">
        <template #default="{ row }">
          <el-tag v-if="getContractStatus(row.order_id) === 'signed'" type="success" size="small">已签署</el-tag>
          <el-tag v-else-if="getContractStatus(row.order_id) === 'pending'" type="warning" size="small">待签署</el-tag>
          <el-tag v-else type="info" size="small">无协议</el-tag>
        </template>
      </el-table-column>
      <el-table-column prop="status" label="状态" width="90">
        <template #default="{ row }">
          <el-tag :type="row.status === 'completed' ? 'success' : 'primary'" size="small">{{ row.status === 'completed' ? '已完成' : '待上' }}</el-tag>
        </template>
      </el-table-column>
      <el-table-column label="操作" width="180">
        <template #default="{ row }">
          <el-button size="small" text @click="openDialog(row)">编辑</el-button>
          <el-button size="small" text type="danger" @click="remove(row.id)">删除</el-button>
        </template>
      </el-table-column>
    </el-table>

    <el-dialog v-model="dialogVisible" :title="form.id ? '编辑课时' : '新增课时'" width="520px">
      <el-alert v-if="form.order_id && getContractStatus(form.order_id) !== 'signed'" 
        title="该订单协议尚未签署，请确认客户已签署协议后再开始上课！" 
        type="warning" :closable="false" style="margin-bottom: 16px;" show-icon />
      <el-form :model="form" label-width="90px">
        <el-form-item label="订单">
          <el-select v-model="form.order_id" filterable style="width: 100%" @change="onOrderChange">
            <el-option v-for="o in orders" :key="o.id" :label="o.pet?.name + ' - ' + o.course?.name" :value="o.id" />
          </el-select>
        </el-form-item>
        <el-form-item label="教练">
          <el-select v-model="form.trainer_id" filterable style="width: 100%">
            <el-option v-for="s in trainers" :key="s.id" :label="s.name" :value="s.id" />
          </el-select>
        </el-form-item>
        <el-form-item label="上课时间">
          <el-date-picker v-model="form.session_date" type="datetime" value-format="YYYY-MM-DDTHH:mm:ss" style="width: 100%" />
        </el-form-item>
        <el-form-item label="时长"><el-input-number v-model="form.duration_minutes" :min="1" style="width: 100%" /></el-form-item>
        <el-form-item label="内容"><el-input v-model="form.content" type="textarea" :rows="2" /></el-form-item>
        <el-form-item label="效果"><el-input v-model="form.effect" type="textarea" :rows="2" /></el-form-item>
        <el-form-item label="状态">
          <el-select v-model="form.status" style="width: 100%">
            <el-option label="待上" value="scheduled" />
            <el-option label="已完成" value="completed" />
          </el-select>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" @click="submit">保存</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { listTrainingSessions, createTrainingSession, updateTrainingSession, deleteTrainingSession } from '../api/trainingSession.js'
import { listTrainingOrders } from '../api/trainingOrder.js'
import { listStaff } from '../api/staff.js'
import { getContractsByOrder } from '../api/contract.js'

const list = ref([])
const orders = ref([])
const staff = ref([])
const filterOrder = ref('')
const dialogVisible = ref(false)
const form = ref({})
const contractsMap = ref({})

const trainers = computed(() => staff.value.filter(s => s.role === 'trainer'))
const filteredList = computed(() => {
  if (!filterOrder.value) return list.value
  return list.value.filter(s => s.order_id === filterOrder.value)
})

function fmtDate(d) {
  if (!d) return '-'
  return d.split('T').join(' ')
}

function getContractStatus(orderId) {
  const contracts = contractsMap.value[orderId]
  if (!contracts || contracts.length === 0) return null
  return contracts[0].status
}

async function loadContractsForOrders() {
  const map = {}
  for (const o of orders.value) {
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
  list.value = await listTrainingSessions()
  orders.value = await listTrainingOrders()
  staff.value = await listStaff()
  await loadContractsForOrders()
}

function openDialog(row = null) {
  form.value = row ? { ...row } : { duration_minutes: 45, status: 'scheduled', session_date: new Date().toISOString().slice(0, 19) }
  dialogVisible.value = true
}

function onOrderChange() {
}

async function submit() {
  const data = { ...form.value }
  if (data.id) {
    if (data.status === 'completed' && getContractStatus(data.order_id) !== 'signed') {
      try {
        await ElMessageBox.confirm('该订单协议尚未签署，确认要标记为已完成吗？', '提示', { type: 'warning' })
      } catch {
        return
      }
    }
    await updateTrainingSession(data.id, data)
  } else {
    await createTrainingSession(data)
  }
  dialogVisible.value = false
  await load()
}

async function remove(id) {
  await ElMessageBox.confirm('确认删除该课时？', '提示', { type: 'warning' })
  await deleteTrainingSession(id)
  await load()
}

onMounted(load)
</script>

<style scoped>
.toolbar { margin-bottom: 12px; }
</style>
