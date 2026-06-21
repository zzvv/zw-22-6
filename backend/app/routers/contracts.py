from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from typing import List, Optional
from datetime import datetime
from app.core.database import get_db
from app.models.models import ContractTemplate, Contract, Customer, Pet, Boarding, TrainingOrder
from app.schemas.schemas import ContractTemplateOut, ContractTemplateCreate, ContractOut, ContractCreate, ContractSign
from app.routers.auth import get_current_user

router = APIRouter()

@router.get("/templates", response_model=List[ContractTemplateOut])
def list_templates(type: Optional[str] = None, is_active: Optional[bool] = None, db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    q = db.query(ContractTemplate)
    if type: q = q.filter(ContractTemplate.type == type)
    if is_active is not None: q = q.filter(ContractTemplate.is_active == is_active)
    return q.order_by(ContractTemplate.created_at.desc()).all()

@router.post("/templates", response_model=ContractTemplateOut)
def create_template(data: ContractTemplateCreate, db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    t = ContractTemplate(**data.dict())
    db.add(t); db.commit(); db.refresh(t)
    return t

@router.put("/templates/{tid}", response_model=ContractTemplateOut)
def update_template(tid: int, data: ContractTemplateCreate, db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    t = db.query(ContractTemplate).filter(ContractTemplate.id == tid).first()
    if not t: raise HTTPException(status_code=404, detail="模板不存在")
    for k, v in data.dict().items(): setattr(t, k, v)
    db.commit(); db.refresh(t); return t

@router.delete("/templates/{tid}")
def delete_template(tid: int, db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    t = db.query(ContractTemplate).filter(ContractTemplate.id == tid).first()
    if not t: raise HTTPException(status_code=404, detail="模板不存在")
    db.delete(t); db.commit()
    return {"message": "模板已删除"}

@router.get("", response_model=List[ContractOut])
def list_contracts(status: Optional[str] = None, order_type: Optional[str] = None, customer_id: Optional[int] = None, order_id: Optional[int] = None, db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    q = db.query(Contract)
    if status: q = q.filter(Contract.status == status)
    if order_type: q = q.filter(Contract.order_type == order_type)
    if customer_id: q = q.filter(Contract.customer_id == customer_id)
    if order_id: q = q.filter(Contract.order_id == order_id)
    return q.order_by(Contract.created_at.desc()).all()

@router.get("/{cid}", response_model=ContractOut)
def get_contract(cid: int, db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    c = db.query(Contract).filter(Contract.id == cid).first()
    if not c: raise HTTPException(status_code=404, detail="合同不存在")
    return c

@router.post("", response_model=ContractOut)
def create_contract(data: ContractCreate, db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    customer = db.query(Customer).filter(Customer.id == data.customer_id).first()
    if not customer: raise HTTPException(status_code=404, detail="客户不存在")
    
    contract_data = data.dict()
    if data.template_id:
        template = db.query(ContractTemplate).filter(ContractTemplate.id == data.template_id).first()
        if not template: raise HTTPException(status_code=404, detail="模板不存在")
        if not contract_data.get('contract_content'):
            contract_data['contract_content'] = template.content
    
    c = Contract(**contract_data)
    db.add(c); db.commit(); db.refresh(c)
    return c

@router.put("/{cid}/sign", response_model=ContractOut)
def sign_contract(cid: int, data: ContractSign, db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    c = db.query(Contract).filter(Contract.id == cid).first()
    if not c: raise HTTPException(status_code=404, detail="合同不存在")
    if c.status == 'signed':
        raise HTTPException(status_code=400, detail="合同已签署")
    c.status = 'signed'
    c.signed_at = datetime.now()
    c.signed_by = data.signed_by
    if data.remark: c.remark = data.remark
    db.commit(); db.refresh(c); return c

@router.delete("/{cid}")
def delete_contract(cid: int, db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    c = db.query(Contract).filter(Contract.id == cid).first()
    if not c: raise HTTPException(status_code=404, detail="合同不存在")
    db.delete(c); db.commit()
    return {"message": "合同已删除"}

@router.get("/order/{order_type}/{order_id}", response_model=List[ContractOut])
def get_contracts_by_order(order_type: str, order_id: int, db: Session = Depends(get_db), current_user=Depends(get_current_user)):
    return db.query(Contract).filter(
        Contract.order_type == order_type,
        Contract.order_id == order_id
    ).order_by(Contract.created_at.desc()).all()
