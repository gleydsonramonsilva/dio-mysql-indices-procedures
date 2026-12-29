# Otimização com Índices e Stored Procedures Transacionais no MySQL 8.0

## Descrição do Projeto
Este repositório reúne a implementação prática de **indexação estratégica** e **manipulação transacional de dados via Stored Procedures** no **MySQL 8.0 CE** (motor InnoDB). O projeto está dividido em duas etapas principais:

1. **Parte 1 – Índices no Cenário `company`**: Criação de índices orientados às consultas mais frequentes e relevantes do domínio corporativo, equilibrando ganho de performance em leitura (`SELECT`, `JOIN`, `GROUP BY`, `ORDER BY`) e custo de manutenção em escrita.
2. **Parte 2 – Stored Procedures Transacionais nos Cenários `universidade` e `ecommerce`**: Desenvolvimento de procedimentos armazenados com variável de controle (`opcao_p`), estruturas condicionais (`CASE` e `IF`) e controle transacional explícito (`START TRANSACTION`, `COMMIT` e `ROLLBACK`).

---

## Parte 1: Estratégia e Justificativa dos Índices (`company`)

### Perguntas de Negócio Respondidas
1. **Qual o departamento com maior número de pessoas?**
2. **Quais são os departamentos por cidade?**
3. **Qual a relação de empregados por departamento?**

### Índices Criados e Motivo da Escolha
Todos os índices foram criados utilizando a estrutura **B-TREE** (padrão nativo do motor InnoDB no MySQL 8.0), ideal para buscas por igualdade, junções, agrupamentos e ordenações sem necessidade de ordenação extra em disco (*filesort*):

| Tabela | Nome do Índice | Coluna(s) | Tipo | Justificativa Técnica |
| :--- | :--- | :--- | :--- | :--- |
| `employee` | `idx_employee_dno` | `(Dno)` | B-TREE | Chave estrangeira mais acessada nas junções (`JOIN`) e contagens (`COUNT` + `GROUP BY`) entre empregados e departamentos. |
| `employee` | `idx_employee_dno_nome` | `(Dno, Fname, Lname)` | B-TREE | Índice composto (*Covering Index*) que otimiza a listagem ordenada de colaboradores por departamento, evitando *filesort*. |
| `dept_locations` | `idx_dept_locations_dlocation` | `(Dlocation)` | B-TREE | Como a chave primária composta é `(Dnumber, Dlocation)`, consultas ordenadas ou filtradas pela cidade (`Dlocation`) não aproveitam a PK. Este índice resolve esse gargalo. |
| `department` | `idx_department_dname` | `(Dname)` | B-TREE (Unique) | Garante unicidade dos nomes dos departamentos e acelera a ordenação alfabética nos relatórios. |

---

## Parte 2: Stored Procedures com Controle Transacional (`universidade` e `ecommerce`)

### Decisão Arquitetural e Atomicidade (ACID)
* **Isolamento por Domínio:** O script `desafio_indices_procedures-v2.sql` seleciona explicitamente cada banco (`USE universidade;` e `USE ecommerce;`) antes de criar a respectiva procedure, garantindo que cada objeto fique registrado no *schema* correto.
* **Controle Transacional:** Todas as operações de escrita (`INSERT`, `UPDATE`, `DELETE`) iniciam um bloco `START TRANSACTION`, validam regras de negócio via `IF` e concluem com `COMMIT` em caso de sucesso ou `ROLLBACK` em caso de erro de validação ou exceção SQL (`DECLARE EXIT HANDLER FOR SQLEXCEPTION`).

### Mapeamento da Variável de Controle (`opcao_p`)

| Valor de `opcao_p` | Operação | Comportamento |
| :---: | :---: | :--- |
| `1` | `SELECT` | Consulta um registro específico pelo ID ou lista todos os registros ordenados. |
| `2` | `INSERT` | Inicia transação, valida campos obrigatórios e executa `COMMIT` (ou `ROLLBACK` se inválido). |
| `3` | `UPDATE` | Inicia transação, verifica existência do ID, atualiza campos via `COALESCE` e executa `COMMIT`. |
| `4` | `DELETE` | Inicia transação, verifica existência do ID, remove o registro e executa `COMMIT`. |
| `ELSE` | Validação | Retorna mensagem informando as opções válidas (`1` a `4`). |

---

## Como Executar no MySQL Workbench 8.0 CE

1. Baixe o arquivo `desafio_indices_procedures-v2.sql` deste repositório.
2. Abra o **MySQL Workbench 8.0 CE** e conecte-se à sua instância local do MySQL.
3. Abra o script via `File > Open SQL Script...` e execute todo o conteúdo (`Ctrl + Shift + Enter`).
4. Utilize o comando `EXPLAIN` antes das consultas `SELECT` da **Parte 1** para verificar o uso dos índices criados no plano de execução.
5. No painel **Schemas**, atualize a lista e expanda `universidade > Stored Procedures` e `ecommerce > Stored Procedures` para inspecionar e testar as procedures criadas.
# dio-mysql-indices-procedures
