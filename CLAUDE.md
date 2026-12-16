# MHPEP / pepmh — instruções para o Claude Code

Prontuário eletrônico e gestão de consultório, a partir do sistema PEPMH, sem dados de pacientes nesta cópia. Dono: Harrison Costa. Comunicação e interface sempre em português (pt-BR).

## Stack e onde fica cada coisa

- Frontend em JavaScript puro em `src/`; `scripts/build.py` gera o `dist/` (servidor Bun único); banco Supabase (Postgres com RLS por clínica), migrações em `banco/migracoes/`, arquivos em `supabase/`.
- Agendamento público conhecido: pepmh-web-production.up.railway.app/#/agendar/mhcuidar.
- Sem comando de teste no package.json; confira o README e o scripts/build.py.

## Regras que não mudam

- **IA do produto é só Gemini** (Google), nunca OpenAI. Nunca cole chave, senha ou token no código ou no chat; credencial só em variável de ambiente ou no cofre seguro.
- Comunicação e interface sempre em português (pt-BR), tom natural, sem emojis decorativos.
- Nada de nova exposição pública (link, túnel, funnel), gasto ou serviço pago sem aprovação do Harrison.
- Dado de paciente é sensível: nunca dado real em código, teste, log ou chat; RLS por clínica não pode ser afrouxada.
- Sempre "Doutora Mayara Miranda" por extenso nas telas da MH Cuidar.
## Como trabalhar gastando pouco crédito

- Uma tarefa por sessão, descrita em uma frase. Terminou, encerre a sessão; assunto novo, sessão nova.
- Antes de executar mudança grande, apresente o plano curto e espere aprovação.
- Leia só os arquivos da tarefa. Não varra o repositório inteiro para se localizar; se não souber onde algo fica, pergunte ou use busca pontual por nome.
- Não releia arquivo que já está no contexto da sessão.
- Implemente e teste na mesma tarefa, com o comando indicado acima quando houver.
- Commit pequeno e descritivo ao fim de cada tarefa aprovada, em português.
- Se algo falhar duas vezes do mesmo jeito, pare e relate o erro em vez de insistir em tentativas caras.

## Estado em 16/12/2026

- Decisões pendentes sobre Supabase e Vercel; deploys do pepmh2 falharam em 10-11/12/2026 e não foram investigados a fundo.
