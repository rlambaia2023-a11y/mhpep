# MHPEP

Prontuário eletrônico e gestão de consultório, com o nome mhpep.

Base: o sistema PEPMH enviado pelo usuário em 2026-11-03 (`pepmh-completo.zip`), usado como padrão porque já está quase pronto. Esta pasta é a cópia local renomeada, só com código e estrutura de banco, sem dados de pacientes.

## O que já vem pronto

- Front-end em JavaScript puro, sem dependências (`src/`, 3.178 linhas no total das telas)
- `scripts/build.py` gera o `dist/` (um único servidor Bun)
- Banco Supabase (Postgres + RLS por clínica): 17 migrações em `banco/migracoes/` e retrato atual em `banco/esquema-atual/`
- Módulos: início com próximo paciente, agenda (dia/semana, conflitos, confirmação por WhatsApp), pacientes, prontuário (resumo automático, anamnese versionada, odontograma permanente/decíduo, evolução, plano de tratamento com orçamento e cobrança, documentos, financeiro, retornos), prescrições e laudos em PDF (receituário simples e de controle especial, atestado, declaração, carta, exames, cirurgia, laudo, modelos, checagem de alergia), financeiro, precificador, convênios, relatórios, estoque, marketing (aniversariantes, recall, campanhas), CRM, central de ideias e configurações
- Emagrecimento / Tirzepatida: tratamentos, pesagens, estoque e movimentações, acompanhamento semanal, fotos de progresso
- Locais de atendimento, check-in, agendamento público `/#/agendar/<endereco>`, portal do paciente, teleconsulta Google Meet com termo de consentimento
- Perfis: Responsável, Profissional de saúde, Secretária/recepção, Paciente
- Integração Google da clínica: Agenda, Gmail e Drive via `google/Codigo.gs` + funções Supabase em `supabase/functions/` (`reset-link`, `google`, `google-bridge`)
- Hospedagem: Railway via `Dockerfile` (Bun), variáveis `SUPABASE_URL` e `SUPABASE_KEY` (chave pública/anon)

## O que NÃO veio junto, de propósito

- Nenhum dado de paciente: a pasta `dados/` do zip, o `banco/restaurar-dados.sql` e o histórico git não foram copiados
- Nenhuma senha de usuário, nenhuma chave secreta do Google (`gas_secret`) e nenhuma chave service role do Supabase
- Nenhum arquivo do Storage (fotos e PDFs assinados): só a estrutura dos buckets está no esquema

## Teste local já feito (2026-11-03)

- `python3 scripts/build.py` ok, 412.994 bytes de html
- Servidor Bun local na porta 4173: `/health` responde `ok` e a página abre com o título `MHPEP – Prontuário e gestão do consultório`
- Sem `SUPABASE_URL`/`SUPABASE_KEY`, o sistema abre mas não loga: é o comportamento esperado até ligar um banco novo

## O que falta para ir ao ar como mhpep (precisa da decisão do usuário)

1. Criar um projeto Supabase novo e rodar as 17 migrações em ordem
2. Publicar as 3 funções Supabase
3. Criar o serviço na Railway a partir desta pasta, com `SUPABASE_URL` e `SUPABASE_KEY`
4. Configurar a URL do site novo no Supabase (Authentication → URL Configuration)
5. Gerar um novo `gas_secret` em Configurações → Google da clínica, se for usar a integração Google
6. Criar as contas por convite / "Esqueci a senha" (não há senha para migrar)

Detalhe interno: nomes de políticas no SQL (`pepmh_signed_*`) e o valor `source = 'pepmh'` nas migrações foram mantidos como estão, porque são identificadores internos do banco e não aparecem na tela. Se for criar um banco mhpep do zero, dá para renomear depois, sem pressa.

## Desenvolvimento

```bash
python3 scripts/build.py
PORT=4173 bun dist/index.tsx
```
