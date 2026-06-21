<template>
  <el-dialog v-model="visible" title="协议详情" width="720px" @close="handleClose">
    <div v-if="contract" class="contract-detail">
      <div class="contract-header">
        <h3>{{ contract.template?.name || '协议' }}</h3>
        <el-tag :type="contract.status === 'signed' ? 'success' : 'warning'" size="small">
          {{ contract.status === 'signed' ? '已签署' : '待签署' }}
        </el-tag>
      </div>
      
      <div class="contract-info">
        <el-descriptions :column="2" size="small" border>
          <el-descriptions-item label="客户">{{ contract.customer?.name || '-' }}</el-descriptions-item>
          <el-descriptions-item label="宠物">{{ contract.pet?.name || '-' }}</el-descriptions-item>
          <el-descriptions-item label="协议类型">
            {{ contract.order_type === 'boarding' ? '寄养协议' : '训练协议' }}
          </el-descriptions-item>
          <el-descriptions-item label="关联订单">{{ contract.order_id }}</el-descriptions-item>
          <el-descriptions-item label="创建时间">{{ fmtDate(contract.created_at) }}</el-descriptions-item>
          <el-descriptions-item label="签署时间">{{ contract.signed_at ? fmtDate(contract.signed_at) : '-' }}</el-descriptions-item>
          <el-descriptions-item label="签署人" v-if="contract.signed_by">{{ contract.signed_by }}</el-descriptions-item>
        </el-descriptions>
      </div>

      <div class="contract-content">
        <h4>协议内容</h4>
        <div class="content-box">
          <pre>{{ contract.contract_content || contract.template?.content || '暂无内容' }}</pre>
        </div>
      </div>

      <div v-if="contract.status === 'pending'" class="sign-section">
        <el-divider />
        <h4>签署协议</h4>
        <el-form :model="signForm" label-width="80px">
          <el-form-item label="签署人">
            <el-input v-model="signForm.signed_by" placeholder="请输入客户姓名" />
          </el-form-item>
          <el-form-item label="备注">
            <el-input v-model="signForm.remark" type="textarea" :rows="2" />
          </el-form-item>
        </el-form>
      </div>

      <div v-if="contract.remark" class="remark-section">
        <el-divider />
        <h4>备注</h4>
        <p>{{ contract.remark }}</p>
      </div>
    </div>

    <template #footer>
      <el-button @click="handleClose">关闭</el-button>
      <el-button v-if="contract?.status === 'pending'" type="primary" @click="handleSign">
        确认签署
      </el-button>
    </template>
  </el-dialog>
</template>

<script setup>
import { ref, watch } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { getContract, signContract } from '../api/contract.js'

const props = defineProps({
  modelValue: Boolean,
  contractId: Number
})

const emit = defineEmits(['update:modelValue', 'signed'])

const visible = ref(props.modelValue)
const contract = ref(null)
const signForm = ref({
  signed_by: '',
  remark: ''
})

watch(() => props.modelValue, (val) => {
  visible.value = val
  if (val && props.contractId) {
    loadContract()
  }
})

watch(() => props.contractId, (val) => {
  if (visible.value && val) {
    loadContract()
  }
})

watch(visible, (val) => {
  emit('update:modelValue', val)
})

function fmtDate(d) {
  if (!d) return '-'
  return d.split('T').join(' ').substring(0, 19)
}

async function loadContract() {
  contract.value = await getContract(props.contractId)
  signForm.value = {
    signed_by: contract.value.customer?.name || '',
    remark: ''
  }
}

async function handleSign() {
  if (!signForm.value.signed_by) {
    ElMessage.warning('请输入签署人姓名')
    return
  }
  await ElMessageBox.confirm('确认签署该协议？签署后不可修改。', '提示', { type: 'warning' })
  await signContract(props.contractId, signForm.value)
  ElMessage.success('签署成功')
  emit('signed')
  await loadContract()
}

function handleClose() {
  visible.value = false
  contract.value = null
}
</script>

<style scoped>
.contract-detail {
  max-height: 60vh;
  overflow-y: auto;
}
.contract-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: 16px;
}
.contract-header h3 {
  margin: 0;
}
.contract-info {
  margin-bottom: 16px;
}
.contract-content {
  margin-bottom: 16px;
}
.contract-content h4 {
  margin: 0 0 8px 0;
  font-size: 14px;
  color: #333;
}
.content-box {
  background: #f5f7fa;
  padding: 16px;
  border-radius: 4px;
  border: 1px solid #e4e7ed;
}
.content-box pre {
  margin: 0;
  white-space: pre-wrap;
  word-wrap: break-word;
  font-size: 13px;
  line-height: 1.8;
  color: #333;
  font-family: inherit;
}
.sign-section h4,
.remark-section h4 {
  margin: 0 0 12px 0;
  font-size: 14px;
  color: #333;
}
.remark-section p {
  margin: 0;
  color: #666;
  font-size: 13px;
}
</style>
