# Anderson · início da montagem

Esta branch contém a **primeira etapa segura** do Anderson: recebe eventos do WAHA, ignora eventos próprios/grupos, registra contato e mensagem no PostgreSQL e informa se a conversa está elegível. **Não responde clientes ainda**. O envio só será ligado após playbook, revisão humana, áudio e regras de saída estarem testados.

## Estrutura

- `compose.yaml`: n8n, WAHA e PostgreSQL próprios, conectados à rede externa `btw-edge` do BTW OS. WAHA e PostgreSQL não são públicos. Portas 3000 e 5678 só em loopback da VM.
- `sql/001_init.sql`: contatos, mensagens, entregáveis e tarefas. Por padrão, nenhum contato aceita respostas automáticas.
- `workflows/01_entrada_waha.json`: importável no n8n após configurar as credenciais de Header Auth e PostgreSQL.

## Endereços previstos

- Editor n8n: https://n8n.beyondethewave.com.br (ainda não publicado).
- Webhook interno WAHA → n8n: `http://n8n:5678/webhook/anderson-inbound`.
- Painel WAHA: `http://localhost:3000` somente por túnel SSH; não publicar no domínio.

## Preparação na VM

1. Confirmar que `docker network inspect btw-edge` encontra a rede e que as portas loopback 3000 e 5678 estão livres. O Compose do BTW OS mostra `btw-edge`; não mexer nos volumes existentes.
2. Copiar `.env.example` para `.env`, definir tags de imagens testadas e segredos longos. `chmod 600 .env`. A chave `N8N_ENCRYPTION_KEY` deve permanecer estável em backups.
3. No Caddy do BTW OS, adicionar bloco para `http://n8n.{$DOMAIN}` (`n8n.beyondethewave.com.br` quando `DOMAIN=beyondethewave.com.br`) com `reverse_proxy n8n:5678`, importando a política `seguranca`. Configurar o túnel Cloudflare para encaminhar esse hostname ao Caddy e proteger **o editor** com Cloudflare Access. O WAHA usa webhook interno e não precisa de rota pública.
4. Executar `docker compose config` e então `docker compose up -d`. Não executar antes de preencher os segredos e confirmar tags.
5. Acessar o n8n no domínio, criar dono com 2FA, importar `01_entrada_waha.json`. Criar credencial Header Auth com nome `X-Anderson-Webhook` e valor igual a `ANDERSON_WEBHOOK_TOKEN`. Criar credencial Postgres apontando para host `postgres`, banco `anderson`, usuário `anderson`. Selecionar as credenciais nos nós.
6. Ativar o workflow. Pelo túnel SSH `ssh -L 3000:127.0.0.1:3000 usuario@vm`, acessar o painel WAHA em `http://localhost:3000`, criar/conectar sessão de **teste**. Conferir webhook `message` e enviar uma mensagem de teste de outro número.
7. Conferir `SELECT * FROM anderson.contacts;` e `SELECT id, external_id, kind FROM anderson.messages;`. Reenviar o mesmo webhook deve manter uma só linha. O workflow não envia mensagens.

O script SQL em `docker-entrypoint-initdb.d` roda somente quando o volume PostgreSQL é novo; aplicar migrações explicitamente em instalações já existentes. Fazer backup antes de mudanças.

## Ativação de um contato depois da primeira mensagem manual

Depois de confirmar a primeira mensagem enviada pela equipe e o consentimento/contexto da conversa, um operador poderá habilitar o contato pelo painel interno. Até o painel existir, este SQL exemplifica a mudança **somente no número de teste**:

```sql
UPDATE anderson.contacts
SET manual_opened = true, automation_enabled = true, updated_at = now()
WHERE chat_id = 'NUMERO_DE_TESTE@c.us' AND opted_out = false;
```

O evento `fromMe` do WAHA nunca ativa isso automaticamente.

## Próximas etapas da implementação

1. Reparar os cinco fluxos auxiliares com conflitos de merge da secretária original; transplantar apenas áudio/memória/transferência pertinentes à BTW.
2. Criar transcrição de áudio, fila curta de mensagens e resposta estruturada com fontes versionadas do playbook.
3. Validador determinístico e revisão humana antes de liberar envio pelo WAHA; opt-out e pausa global.
4. Cadastro de campanhas e peças, cobrança de feedback, máximo de um lembrete e avisos ao responsável.
5. Testes end-to-end em número isolado, backups e recuperação de sessão.

Não colocar credenciais reais no Git. Confirmar versão do WAHA/n8n, domínio, recursos da VM e playbook antes de ativar envio.
