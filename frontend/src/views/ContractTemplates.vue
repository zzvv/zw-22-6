<template>
  <div>
    <div class="toolbar">
      <el-button type="primary" @click="openDialog()">新增模板</el-button>
      <el-select v-model="filterType" placeholder="类型" clearable style="width: 120px; margin-left: 12px;">
        <el-option label="寄养" value="boarding" />
        <el-option label="训练" value="training" />
      </el-select>
      <el-select v-model="filterActive" placeholder="状态" clearable style="width: 120px; margin-left: 12px;">
        <el-option label="启用" :value="true" />
        <el-option label="禁用" :value="false" />
      </el-select>
    </div>
    <el-table :data="filteredList" size="small" border>
      <el-table-column prop="name" label="模板名称" width="180" />
      <el-table-column prop="type" label="类型" width="100">
        <template #default="{ row }">
          <el-tag :type="row.type === 'boarding' ? 'success' : 'primary'" size="small">
            {{ row.type === 'boarding' ? '寄养' : '训练' }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column prop="content" label="内容概要" show-overflow-tooltip>
        <template #default="{ row }">{{ row.content.substring(0, 100) }}...</template>
      </el-table-column>
      <el-table-column prop="is_active" label="状态" width="90">
        <template #default="{ row }">
          <el-tag :type="row.is_active ? 'success' : 'info'" size="small">
            {{ row.is_active ? '启用' : '禁用' }}
          </el-tag>
        </template>
      </el-table-column>
      <el-table-column prop="created_at" label="创建时间" width="160">
        <template #default="{ row }">{{ fmtDate(row.created_at) }}</template>
      </el-table-column>
      <el-table-column label="操作" width="180">
        <template #default="{ row }">
          <el-button size="small" text @click="openDialog(row)">编辑</el-button>
          <el-button size="small" text type="danger" @click="remove(row.id)">删除</el-button>
        </template>
      </el-table-column>
    </el-table>

    <el-dialog v-model="dialogVisible" :title="form.id ? '编辑模板' : '新增模板'" width="720px">
      <el-form :model="form" label-width="80px">
        <el-form-item label="模板名称">
          <el-input v-model="form.name" />
        </el-form-item>
        <el-form-item label="类型">
          <el-select v-model="form.type" style="width: 100%">
            <el-option label="寄养协议" value="boarding" />
            <el-option label="训练协议" value="training" />
          </el-select>
        </el-form-item>
        <el-form-item label="状态">
          <el-switch v-model="form.is_active" />
        </el-form-item>
        <el-form-item label="协议内容">
          <el-input v-model="form.content" type="textarea" :rows="12" />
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
import { listContractTemplates, createContractTemplate, updateContractTemplate, deleteContractTemplate } from '../api/contract.js'

const list = ref([])
const filterType = ref('')
const filterActive = ref('')
const dialogVisible = ref(false)
const form = ref({})

const filteredList = computed(() => {
  let result = list.value
  if (filterType.value) {
    result = result.filter(t => t.type === filterType.value)
  }
  if (filterActive.value !== '') {
    result = result.filter(t => t.is_active === filterActive.value)
  }
  return result
})

function fmtDate(d) {
  if (!d) return '-'
  return d.split('T').join(' ').substring(0, 19)
}

async function load() {
  list.value = await listContractTemplates()
}

function openDialog(row = null) {
  form.value = row ? { ...row } : { name: '', type: 'boarding', content: '', is_active: true }
  dialogVisible.value = true
}

async function submit() {
  if (!form.value.name || !form.value.content) {
    ElMessage.warning('请填写完整信息')
    return
  }
  const data = { ...form.value }
  if (data.id) {
    await updateContractTemplate(data.id, data)
    ElMessage.success('更新成功')
  } else {
    await createContractTemplate(data)
    ElMessage.success('创建成功')
  }
  dialogVisible.value = false
  await load()
}

async function remove(id) {
  await ElMessageBox.confirm('确认删除该模板？', '提示', { type: 'warning' })
  await deleteContractTemplate(id)
  ElMessage.success('删除成功')
  await load()
}

onMounted(load)
</script>

<style scoped>
.toolbar { margin-bottom: 12px; }
</style>
