# Lista de Tarefas — PHP + MySQL 8.4 + Apache2 (proxy reverso) + BIND9

CRUD didático em PHP/mysqli, organizado para rodar em uma VM **Debian 13**:
DNS (BIND9) → Apache (vhost frontend com proxy reverso) → Apache (vhost backend com PHP) → MySQL.

> Guia completo, passo a passo: **[docs/ROTEIRO_MYSQL_APACHE_DEBIAN13.md](docs/ROTEIRO_MYSQL_APACHE_DEBIAN13.md)**

## Estrutura

```
app/            conexao.php (fora do DocumentRoot)
public/         DocumentRoot: index, adicionar, editar, atualizar, excluir, css/
config/         config.exemplo.php (modelo; a config real fica em /etc/lista-tarefas/)
database/       01_criar_banco, 02_schema, 03_usuario_app, 04_dados_exemplo, verificar
scripts/        configurar_banco.sh, verificar_ambiente.sh
infra/apache/   tarefas-backend.conf (127.0.0.1:8080) e tarefas-frontend.conf (proxy :80)
infra/bind9/    zona db.lab.internal e trecho do named.conf.local
infra/mysql/    99-lista-tarefas.cnf (bind-address = 127.0.0.1, utf8mb4)
docs/           roteiro de instalação e integração
```

## Resumo rápido (MySQL já instalado conforme o roteiro)

```bash
sudo ./scripts/configurar_banco.sh        # banco, tabelas, usuário app_tarefas e config do PHP
sudo cp -r app public /var/www/lista-tarefas/
sudo ./scripts/verificar_ambiente.sh      # diagnóstico ponta a ponta
```

## O que mudou

- `conexao.php` não usa mais `root` sem senha: lê `/etc/lista-tarefas/config.php` (usuário `app_tarefas`, privilégios mínimos).
- Erros de banco são registrados no log e o usuário vê uma mensagem genérica.
- O SQL foi dividido em etapas numeradas e é idempotente (`IF NOT EXISTS`, seed só com tabela vazia).
- A tabela ganhou `data_atualizacao`, índice em `status` e engine InnoDB explícita.
- Apenas `public/` é exposto pela web; o MySQL atende somente em localhost.

> Projeto didático. Para produção, acrescente autenticação, proteção CSRF, HTTPS e autorização.
