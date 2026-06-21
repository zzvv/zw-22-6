import request from './request.js'

export function listContractTemplates(params) {
  return request.get('/contracts/templates', { params })
}

export function createContractTemplate(data) {
  return request.post('/contracts/templates', data)
}

export function updateContractTemplate(id, data) {
  return request.put(`/contracts/templates/${id}`, data)
}

export function deleteContractTemplate(id) {
  return request.delete(`/contracts/templates/${id}`)
}

export function listContracts(params) {
  return request.get('/contracts', { params })
}

export function getContract(id) {
  return request.get(`/contracts/${id}`)
}

export function createContract(data) {
  return request.post('/contracts', data)
}

export function signContract(id, data) {
  return request.put(`/contracts/${id}/sign`, data)
}

export function deleteContract(id) {
  return request.delete(`/contracts/${id}`)
}

export function getContractsByOrder(orderType, orderId) {
  return request.get(`/contracts/order/${orderType}/${orderId}`)
}
