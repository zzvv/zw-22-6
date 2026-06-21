CREATE DATABASE IF NOT EXISTS pet_crm_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE pet_crm_db;

CREATE TABLE IF NOT EXISTS users (
  id INT AUTO_INCREMENT PRIMARY KEY,
  username VARCHAR(50) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  real_name VARCHAR(50),
  phone VARCHAR(20),
  role VARCHAR(20) DEFAULT 'staff',
  is_active TINYINT(1) DEFAULT 1,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS customers (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(50) NOT NULL,
  phone VARCHAR(20),
  address VARCHAR(255),
  email VARCHAR(100),
  remark TEXT,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS pets (
  id INT AUTO_INCREMENT PRIMARY KEY,
  owner_id INT,
  name VARCHAR(50) NOT NULL,
  breed VARCHAR(50),
  species VARCHAR(20) DEFAULT 'dog',
  gender VARCHAR(10),
  birthday DATE,
  weight DECIMAL(5,2),
  color VARCHAR(30),
  character_note TEXT,
  diet_note TEXT,
  medical_note TEXT,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (owner_id) REFERENCES customers(id)
);

CREATE TABLE IF NOT EXISTS health_records (
  id INT AUTO_INCREMENT PRIMARY KEY,
  pet_id INT,
  record_type VARCHAR(20) NOT NULL,
  record_date DATE NOT NULL,
  next_date DATE,
  description TEXT,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (pet_id) REFERENCES pets(id)
);

CREATE TABLE IF NOT EXISTS kennels (
  id INT AUTO_INCREMENT PRIMARY KEY,
  code VARCHAR(20) NOT NULL UNIQUE,
  size VARCHAR(20) DEFAULT 'medium',
  status VARCHAR(20) DEFAULT 'available',
  remark TEXT,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS staff (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(50) NOT NULL,
  phone VARCHAR(20),
  role VARCHAR(20) DEFAULT 'caretaker',
  hire_date DATE,
  is_active TINYINT(1) DEFAULT 1,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS boardings (
  id INT AUTO_INCREMENT PRIMARY KEY,
  pet_id INT,
  kennel_id INT,
  check_in DATETIME NOT NULL,
  check_out DATETIME,
  daily_fee DECIMAL(10,2) DEFAULT 0,
  status VARCHAR(20) DEFAULT 'checked_in',
  total_fee DECIMAL(10,2) DEFAULT 0,
  remark TEXT,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (pet_id) REFERENCES pets(id),
  FOREIGN KEY (kennel_id) REFERENCES kennels(id)
);

CREATE TABLE IF NOT EXISTS daily_cares (
  id INT AUTO_INCREMENT PRIMARY KEY,
  boarding_id INT,
  care_date DATE NOT NULL,
  food_status VARCHAR(20),
  poop_status VARCHAR(20),
  mood VARCHAR(20),
  photo_url VARCHAR(255),
  note TEXT,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (boarding_id) REFERENCES boardings(id)
);

CREATE TABLE IF NOT EXISTS training_courses (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL,
  category VARCHAR(50),
  duration_minutes INT DEFAULT 45,
  session_count INT DEFAULT 1,
  price DECIMAL(10,2) DEFAULT 0,
  description TEXT,
  is_active TINYINT(1) DEFAULT 1,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS training_orders (
  id INT AUTO_INCREMENT PRIMARY KEY,
  pet_id INT,
  course_id INT,
  trainer_id INT,
  total_sessions INT DEFAULT 0,
  used_sessions INT DEFAULT 0,
  amount DECIMAL(10,2) DEFAULT 0,
  status VARCHAR(20) DEFAULT 'active',
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (pet_id) REFERENCES pets(id),
  FOREIGN KEY (course_id) REFERENCES training_courses(id),
  FOREIGN KEY (trainer_id) REFERENCES staff(id)
);

CREATE TABLE IF NOT EXISTS training_sessions (
  id INT AUTO_INCREMENT PRIMARY KEY,
  order_id INT,
  trainer_id INT,
  session_date DATETIME NOT NULL,
  duration_minutes INT DEFAULT 45,
  content TEXT,
  effect TEXT,
  status VARCHAR(20) DEFAULT 'scheduled',
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (order_id) REFERENCES training_orders(id),
  FOREIGN KEY (trainer_id) REFERENCES staff(id)
);

CREATE TABLE IF NOT EXISTS products (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL,
  category VARCHAR(50),
  price DECIMAL(10,2) DEFAULT 0,
  stock INT DEFAULT 0,
  unit VARCHAR(20),
  is_active TINYINT(1) DEFAULT 1,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS sale_orders (
  id INT AUTO_INCREMENT PRIMARY KEY,
  customer_id INT,
  total_amount DECIMAL(10,2) DEFAULT 0,
  paid_amount DECIMAL(10,2) DEFAULT 0,
  status VARCHAR(20) DEFAULT 'unpaid',
  remark TEXT,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (customer_id) REFERENCES customers(id)
);

CREATE TABLE IF NOT EXISTS sale_items (
  id INT AUTO_INCREMENT PRIMARY KEY,
  order_id INT,
  product_id INT,
  quantity INT DEFAULT 1,
  unit_price DECIMAL(10,2) DEFAULT 0,
  FOREIGN KEY (order_id) REFERENCES sale_orders(id),
  FOREIGN KEY (product_id) REFERENCES products(id)
);

-- seed
INSERT INTO users (username, password_hash, real_name, role) VALUES
('admin', '$2b$12$K0ByB.6YI2/OYrB4fQOYLe6QdRg6XnYlYqYqYqYqYqYqYqYqYqYqY', '管理员', 'admin'),
('staff', '$2b$12$K0ByB.6YI2/OYrB4fQOYLe6QdRg6XnYlYqYqYqYqYqYqYqYqYqYqY', '店员', 'staff')
ON DUPLICATE KEY UPDATE username=username;

INSERT INTO kennels (code, size, status) VALUES
('A01', 'small', 'available'), ('A02', 'medium', 'available'), ('A03', 'large', 'available'),
('B01', 'small', 'available'), ('B02', 'medium', 'available')
ON DUPLICATE KEY UPDATE code=code;

INSERT INTO staff (name, phone, role) VALUES
('王教练', '13800001111', 'trainer'),
('李护理', '13800002222', 'caretaker')
ON DUPLICATE KEY UPDATE name=name;

INSERT INTO training_courses (name, category, duration_minutes, session_count, price, description) VALUES
('基础服从', 'obedience', 45, 10, 1200, '坐下、握手、召回等基础指令'),
('定点排便', 'toilet', 30, 8, 800, '室内定点排便训练'),
('社交脱敏', 'social', 45, 6, 900, '适应陌生人、宠物和环境')
ON DUPLICATE KEY UPDATE name=name;

INSERT INTO products (name, category, price, stock, unit) VALUES
('皇家狗粮 2kg', 'food', 168, 20, '袋'),
('冻干鸡肉粒', 'snack', 45, 50, '罐'),
('宠物沐浴露', 'daily', 68, 15, '瓶')
ON DUPLICATE KEY UPDATE name=name;

CREATE TABLE IF NOT EXISTS contract_templates (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL,
  type VARCHAR(20) NOT NULL,
  content TEXT NOT NULL,
  is_active TINYINT(1) DEFAULT 1,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS contracts (
  id INT AUTO_INCREMENT PRIMARY KEY,
  template_id INT,
  customer_id INT,
  pet_id INT,
  order_type VARCHAR(20) NOT NULL,
  order_id INT NOT NULL,
  status VARCHAR(20) DEFAULT 'pending',
  signed_at DATETIME,
  signed_by VARCHAR(50),
  contract_content TEXT,
  remark TEXT,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (template_id) REFERENCES contract_templates(id),
  FOREIGN KEY (customer_id) REFERENCES customers(id),
  FOREIGN KEY (pet_id) REFERENCES pets(id)
);

INSERT INTO contract_templates (name, type, content, is_active) VALUES
('寄养服务免责协议', 'boarding', '寄养服务免责协议

甲方（宠物主人）：____________________
联系电话：____________________

乙方（寄养中心）：宠物寄养训练中心

一、服务内容
乙方为甲方宠物提供寄养服务，包括日常喂养、清洁护理、定时遛放等基本服务。

二、甲方责任与义务
1. 甲方应如实告知宠物的健康状况、性格特点、饮食习惯等信息。
2. 甲方应确保宠物已完成必要的疫苗接种，并提供相关证明。
3. 宠物在寄养期间如因自身健康原因或不可预见的突发状况导致受伤、生病或死亡，乙方不承担责任。
4. 甲方应按时支付寄养费用。

三、乙方责任与义务
1. 乙方应妥善照顾宠物，按约定提供服务。
2. 乙方应保持寄养环境清洁卫生。
3. 如遇宠物突发疾病，乙方应及时通知甲方并协助送医，相关费用由甲方承担。

四、其他约定
1. 本协议自双方签字之日起生效。
2. 本协议一式两份，甲乙双方各执一份。

甲方签字：____________________
日期：____________________

乙方签字：____________________
日期：____________________', 1),
('训练服务免责协议', 'training', '训练服务免责协议

甲方（宠物主人）：____________________
联系电话：____________________

乙方（训练中心）：宠物寄养训练中心

一、服务内容
乙方为甲方宠物提供专业训练服务，根据课程安排进行系统训练。

二、甲方责任与义务
1. 甲方应如实告知宠物的健康状况、性格特点、过往训练经历等信息。
2. 甲方应确保宠物身体健康，无传染性疾病。
3. 训练效果因宠物个体差异而有所不同，乙方不保证完全达到预期效果。
4. 宠物在训练过程中如因自身健康原因或不可预见的突发状况导致受伤、生病或死亡，乙方不承担责任。
5. 甲方应按时支付训练费用。

三、乙方责任与义务
1. 乙方应根据课程安排提供专业训练服务。
2. 乙方训练人员应具备专业资质和经验。
3. 如遇宠物突发状况，乙方应及时通知甲方并协助处理。

四、其他约定
1. 本协议自双方签字之日起生效。
2. 本协议一式两份，甲乙双方各执一份。

甲方签字：____________________
日期：____________________

乙方签字：____________________
日期：____________________', 1)
ON DUPLICATE KEY UPDATE name=name;
