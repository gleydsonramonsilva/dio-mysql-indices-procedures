-- ============================================================================
-- PROJETO: Otimização com Índices e Manipulação de Dados via Stored Procedures
-- SGBD: MySQL 8.0 CE (Engine InnoDB)
-- ============================================================================

-- ****************************************************************************
-- PARTE 1: CRIAÇÃO DE ÍNDICES E CONSULTAS (CENÁRIO COMPANY)
-- ****************************************************************************
USE company;

-- 1. Inserindo departamentos
INSERT INTO department (Dname, Dnumber, Mgr_ssn, Mgr_start_date) VALUES
('Research', 5, '333445555', '1988-05-22'),
('Administration', 4, '987654321', '1995-01-01'),
('Headquarters', 1, '888665555', '1981-06-19');

-- 2. Inserindo localizações dos departamentos
INSERT INTO dept_locations (Dnumber, Dlocation) VALUES
(1, 'Houston'),
(4, 'Stafford'),
(5, 'Bellaire'),
(5, 'Sugarland'),
(5, 'Houston');

-- 3. Inserindo empregados
INSERT INTO employee (Fname, Minit, Lname, Ssn, Bdate, Address, Sex, Salary, Super_ssn, Dno) VALUES
('John', 'B', 'Smith', '123456789', '1965-01-09', '731 Fondren, Houston, TX', 'M', 30000.00, '333445555', 5),
('Franklin', 'T', 'Wong', '333445555', '1955-12-08', '638 Voss, Houston, TX', 'M', 40000.00, '888665555', 5),
('Alicia', 'J', 'Zelaya', '999887777', '1968-01-19', '3321 Castle, Spring, TX', 'F', 25000.00, '987654321', 4),
('Jennifer', 'S', 'Wallace', '987654321', '1941-06-20', '291 Berry, Bellaire, TX', 'F', 43000.00, '888665555', 4),
('Ramesh', 'K', 'Narayan', '666884444', '1962-09-15', '975 Fire Oak, Humble, TX', 'M', 38000.00, '333445555', 5),
('Joyce', 'A', 'English', '453453453', '1972-07-31', '5631 Rice, Houston, TX', 'F', 25000.00, '333445555', 5),
('Ahmad', 'V', 'Jabbar', '987987987', '1969-03-29', '980 Dallas, Houston, TX', 'M', 25000.00, '987654321', 4),
('James', 'E', 'Borg', '888665555', '1937-11-10', '450 Stone, Houston, TX', 'M', 55000.00, NULL, 1);

CREATE DATABASE IF NOT EXISTS company
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE company;

-- Estrutura base (criada apenas se ainda não existir)
CREATE TABLE IF NOT EXISTS department (
  Dname VARCHAR(30) NOT NULL,
  Dnumber INT NOT NULL,
  Mgr_ssn CHAR(9) NOT NULL,
  Mgr_start_date DATE,
  PRIMARY KEY (Dnumber)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS dept_locations (
  Dnumber INT NOT NULL,
  Dlocation VARCHAR(30) NOT NULL,
  PRIMARY KEY (Dnumber, Dlocation),
  CONSTRAINT fk_dept_locations_dept
    FOREIGN KEY (Dnumber) REFERENCES department(Dnumber)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS employee (
  Fname VARCHAR(20) NOT NULL,
  Minit CHAR(1),
  Lname VARCHAR(20) NOT NULL,
  Ssn CHAR(9) NOT NULL,
  Bdate DATE,
  Address VARCHAR(60),
  Sex CHAR(1),
  Salary DECIMAL(10, 2),
  Super_ssn CHAR(9),
  Dno INT NOT NULL,
  PRIMARY KEY (Ssn),
  CONSTRAINT fk_employee_dept
    FOREIGN KEY (Dno) REFERENCES department(Dnumber)
    ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ----------------------------------------------------------------------------
-- Criação dos Índices Estratégicos (Tipo: B-TREE - padrão InnoDB)
-- ----------------------------------------------------------------------------

-- 1. Acelera JOIN e GROUP BY entre employee e department
ALTER TABLE employee
  ADD INDEX idx_employee_dno (Dno) USING BTREE;

-- 2. Covering Index para listar empregados ordenados por departamento sem filesort
CREATE INDEX idx_employee_dno_nome
  ON employee (Dno, Fname, Lname) USING BTREE;

-- 3. Otimiza buscas e ordenações por cidade (segunda coluna da PK composta)
CREATE INDEX idx_dept_locations_dlocation
  ON dept_locations (Dlocation) USING BTREE;

-- 4. Garante unicidade e acelera ordenação pelo nome do departamento
ALTER TABLE department
  ADD UNIQUE INDEX idx_department_dname (Dname) USING BTREE;

-- Verificação dos índices criados
SHOW INDEX FROM employee;
SHOW INDEX FROM dept_locations;
SHOW INDEX FROM department;

-- ----------------------------------------------------------------------------
-- Queries da Parte 1
-- ----------------------------------------------------------------------------

-- Pergunta 1: Qual o departamento com maior número de pessoas?
SELECT
  d.Dnumber AS codigo_departamento,
  d.Dname AS departamento,
  COUNT(e.Ssn) AS total_empregados
FROM department d
INNER JOIN employee e ON e.Dno = d.Dnumber
GROUP BY d.Dnumber, d.Dname
ORDER BY total_empregados DESC
LIMIT 1;

-- Pergunta 2: Quais são os departamentos por cidade?
SELECT
  dl.Dlocation AS cidade,
  d.Dnumber AS codigo_departamento,
  d.Dname AS departamento
FROM dept_locations dl
INNER JOIN department d ON d.Dnumber = dl.Dnumber
ORDER BY dl.Dlocation ASC, d.Dname ASC;

-- Pergunta 3: Relação de empregados por departamento
SELECT
  d.Dnumber AS codigo_departamento,
  d.Dname AS departamento,
  e.Ssn AS matricula,
  CONCAT(e.Fname, ' ', COALESCE(CONCAT(e.Minit, '. '), ''), e.Lname) AS nome_completo
FROM department d
INNER JOIN employee e ON e.Dno = d.Dnumber
ORDER BY d.Dname ASC, e.Fname ASC, e.Lname ASC;


-- ****************************************************************************
-- PARTE 2A: STORED PROCEDURE COM VARIÁVEL DE CONTROLE - UNIVERSIDADE
-- ****************************************************************************
CREATE DATABASE IF NOT EXISTS universidade
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

-- Seleção explícita do banco antes da criação da procedure
USE universidade;

CREATE TABLE IF NOT EXISTS aluno (
  id_aluno INT AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(60) NOT NULL,
  matricula VARCHAR(20) NOT NULL UNIQUE,
  curso VARCHAR(50) NOT NULL,
  email VARCHAR(80) NOT NULL UNIQUE,
  data_cadastro DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

DROP PROCEDURE IF EXISTS sp_gerenciar_aluno;

DELIMITER $$
CREATE PROCEDURE sp_gerenciar_aluno(
  IN opcao_p INT,              -- 1: SELECT | 2: INSERT | 3: UPDATE | 4: DELETE
  IN id_aluno_p INT,
  IN nome_p VARCHAR(60),
  IN matricula_p VARCHAR(20),
  IN curso_p VARCHAR(50),
  IN email_p VARCHAR(80)
)
BEGIN
  CASE opcao_p
    WHEN 1 THEN
      -- SELECT: consulta por ID se informado, ou lista todos os alunos
      IF id_aluno_p IS NOT NULL AND id_aluno_p > 0 THEN
        SELECT * FROM aluno WHERE id_aluno = id_aluno_p;
      ELSE
        SELECT * FROM aluno ORDER BY nome ASC;
      END IF;

    WHEN 2 THEN
      -- INSERT: valida campos obrigatórios antes de inserir
      IF nome_p IS NULL OR matricula_p IS NULL OR curso_p IS NULL OR email_p IS NULL THEN
        SELECT 'Erro: Todos os dados do aluno são obrigatórios para inserção.' AS mensagem;
      ELSE
        INSERT INTO aluno (nome, matricula, curso, email, data_cadastro)
        VALUES (nome_p, matricula_p, curso_p, email_p, NOW());
        SELECT 'Aluno inserido com sucesso!' AS mensagem, LAST_INSERT_ID() AS id_gerado;
      END IF;

    WHEN 3 THEN
      -- UPDATE: atualiza os dados do aluno informado
      IF id_aluno_p IS NULL OR NOT EXISTS (SELECT 1 FROM aluno WHERE id_aluno = id_aluno_p) THEN
        SELECT 'Erro: Aluno não encontrado para atualização.' AS mensagem;
      ELSE
        UPDATE aluno
        SET nome = COALESCE(nome_p, nome),
            matricula = COALESCE(matricula_p, matricula),
            curso = COALESCE(curso_p, curso),
            email = COALESCE(email_p, email)
        WHERE id_aluno = id_aluno_p;
        SELECT 'Dados do aluno atualizados com sucesso!' AS mensagem;
      END IF;

    WHEN 4 THEN
      -- DELETE: remove o aluno pelo ID
      IF id_aluno_p IS NULL OR NOT EXISTS (SELECT 1 FROM aluno WHERE id_aluno = id_aluno_p) THEN
        SELECT 'Erro: Aluno não encontrado para remoção.' AS mensagem;
      ELSE
        DELETE FROM aluno WHERE id_aluno = id_aluno_p;
        SELECT 'Aluno removido com sucesso!' AS mensagem;
      END IF;

    ELSE
      SELECT 'Opção inválida! Utilize: 1 (SELECT), 2 (INSERT), 3 (UPDATE) ou 4 (DELETE).' AS mensagem;
  END CASE;
END $$
DELIMITER ;

-- Chamadas de teste no banco UNIVERSIDADE
CALL sp_gerenciar_aluno(2, NULL, 'Carlos Eduardo Silva', '2026001', 'Ciência da Computação', 'carlos.silva@uni.edu.br');
CALL sp_gerenciar_aluno(2, NULL, 'Mariana Costa', '2026002', 'Engenharia de Software', 'mariana.costa@uni.edu.br');
CALL sp_gerenciar_aluno(1, NULL, NULL, NULL, NULL, NULL);
CALL sp_gerenciar_aluno(3, 1, 'Carlos Eduardo Silva', '2026001', 'Sistemas de Informação', 'carlos.silva@uni.edu.br');
CALL sp_gerenciar_aluno(4, 2, NULL, NULL, NULL, NULL);
CALL sp_gerenciar_aluno(1, NULL, NULL, NULL, NULL, NULL);


-- ****************************************************************************
-- PARTE 2B: STORED PROCEDURE COM VARIÁVEL DE CONTROLE - E-COMMERCE
-- ****************************************************************************
CREATE DATABASE IF NOT EXISTS ecommerce
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

-- Seleção explícita do banco antes da criação da procedure
USE ecommerce;

CREATE TABLE IF NOT EXISTS produto (
  id_produto INT AUTO_INCREMENT PRIMARY KEY,
  nome_produto VARCHAR(80) NOT NULL,
  categoria VARCHAR(40) NOT NULL,
  preco DECIMAL(10, 2) NOT NULL,
  estoque INT NOT NULL DEFAULT 0,
  atualizado_em DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

DROP PROCEDURE IF EXISTS sp_gerenciar_produto;

DELIMITER $$
CREATE PROCEDURE sp_gerenciar_produto(
  IN opcao_p INT,              -- 1: SELECT | 2: INSERT | 3: UPDATE | 4: DELETE
  IN id_produto_p INT,
  IN nome_produto_p VARCHAR(80),
  IN categoria_p VARCHAR(40),
  IN preco_p DECIMAL(10, 2),
  IN estoque_p INT
)
BEGIN
  CASE opcao_p
    WHEN 1 THEN
      -- SELECT: busca produto específico ou lista todo o catálogo
      IF id_produto_p IS NOT NULL AND id_produto_p > 0 THEN
        SELECT * FROM produto WHERE id_produto = id_produto_p;
      ELSE
        SELECT * FROM produto ORDER BY nome_produto ASC;
      END IF;

    WHEN 2 THEN
      -- INSERT: valida preço positivo e insere novo produto
      IF nome_produto_p IS NULL OR preco_p IS NULL OR preco_p <= 0 THEN
        SELECT 'Erro: Nome válido e preço maior que zero são obrigatórios.' AS mensagem;
      ELSE
        INSERT INTO produto (nome_produto, categoria, preco, estoque)
        VALUES (nome_produto_p, COALESCE(categoria_p, 'Geral'), preco_p, COALESCE(estoque_p, 0));
        SELECT 'Produto cadastrado com sucesso!' AS mensagem, LAST_INSERT_ID() AS id_gerado;
      END IF;

    WHEN 3 THEN
      -- UPDATE: atualiza preço, estoque ou dados cadastrais do produto
      IF id_produto_p IS NULL OR NOT EXISTS (SELECT 1 FROM produto WHERE id_produto = id_produto_p) THEN
        SELECT 'Erro: Produto não encontrado para atualização.' AS mensagem;
      ELSE
        UPDATE produto
        SET nome_produto = COALESCE(nome_produto_p, nome_produto),
            categoria = COALESCE(categoria_p, categoria),
            preco = COALESCE(preco_p, preco),
            estoque = COALESCE(estoque_p, estoque)
        WHERE id_produto = id_produto_p;
        SELECT 'Produto atualizado com sucesso!' AS mensagem;
      END IF;

    WHEN 4 THEN
      -- DELETE: exclui o produto do catálogo
      IF id_produto_p IS NULL OR NOT EXISTS (SELECT 1 FROM produto WHERE id_produto = id_produto_p) THEN
        SELECT 'Erro: Produto não encontrado para remoção.' AS mensagem;
      ELSE
        DELETE FROM produto WHERE id_produto = id_produto_p;
        SELECT 'Produto removido com sucesso!' AS mensagem;
      END IF;

    ELSE
      SELECT 'Opção inválida! Utilize: 1 (SELECT), 2 (INSERT), 3 (UPDATE) ou 4 (DELETE).' AS mensagem;
  END CASE;
END $$
DELIMITER ;

-- Chamadas de teste no banco E-COMMERCE
CALL sp_gerenciar_produto(2, NULL, 'Notebook Gamer 16GB', 'Informática', 5499.90, 15);
CALL sp_gerenciar_produto(2, NULL, 'Mouse Sem Fio Ergonômico', 'Periféricos', 149.90, 50);
CALL sp_gerenciar_produto(1, NULL, NULL, NULL, NULL, NULL);
CALL sp_gerenciar_produto(3, 1, NULL, NULL, 5199.90, 12);
CALL sp_gerenciar_produto(4, 2, NULL, NULL, NULL, NULL);
CALL sp_gerenciar_produto(1, NULL, NULL, NULL, NULL, NULL);
