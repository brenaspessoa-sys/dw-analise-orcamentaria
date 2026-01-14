# 📊 Dashboard de Análise de Execução Orçamentária

![Status do Projeto](https://img.shields.io/badge/Status-Concluído-green) ![Power BI](https://img.shields.io/badge/Power%20BI-Desktop-yellow) ![SQL](https://img.shields.io/badge/SQL-PostgreSQL-blue) ![ETL](https://img.shields.io/badge/ETL-Data%20Warehousing-orange)

> **Nota:** Este projeto demonstra o ciclo completo de Business Intelligence: desde a modelagem de dados e tratamento via SQL até a visualização final no Power BI.

---

## 🖼️ Visão Geral do Dashboard

![Capa do Dashboard](./assets/capa_dashboard.png)

Este projeto tem como objetivo analisar a eficiência da **execução orçamentária pública**, permitindo a comparação entre os valores **Empenhados** (reservados) e **Pagos** (efetivados). A solução permite visões detalhadas por Órgão, Função, Programa e evolução temporal.

### 🎯 Problema de Negócio
Os dados brutos de execução financeira geralmente vêm de sistemas transacionais (OLTP) desnormalizados, dificultando análises históricas e comparativas rápidas. O desafio foi transformar esses registros brutos em um modelo analítico confiável para responder:
* Qual a taxa de liquidez (Pago vs. Empenhado) por Órgão?
* Como o orçamento se comporta ao longo dos meses?
* Quais Funções (ex: Saúde, Educação) consomem mais recursos?

---

## 🛠️ Arquitetura e Tecnologias

A solução foi construída em duas camadas principais:

1.  **Camada de Dados (SQL / PostgreSQL):** Criação de um Data Warehouse com arquitetura **Star Schema**.
2.  **Camada de Visualização (Power BI):** Conexão com o DW para criação de métricas DAX e storytelling.

### Estrutura do Repositório
```text
/
├── /sql                  # Scripts de criação do DW e ETL
│   └── script_projeto_modulo01.sql
├── /powerbi              # Arquivo do relatório (.pbix)
├── /assets               # Imagens e documentação visual
└── README.md             # Documentação do projeto
