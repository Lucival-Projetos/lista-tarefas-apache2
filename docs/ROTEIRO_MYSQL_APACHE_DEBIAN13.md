# Roteiro: MySQL integrado ao Apache2 (VirtualHost + proxy reverso) e BIND9 — Debian 13

Adaptado do roteiro *Instalação e Organização de Servidores – Instalação do MySQL* (Prof. Anderson Santos, IFRN Campus Caicó) para o projeto **lista-tarefas-apache** rodando em uma VM **Debian 13 (trixie)**.

Os scripts e arquivos citados estão no repositório (`scripts/`, `database/`, `infra/`). Os passos de configuração foram testados em um ambiente real (MySQL + PHP + Apache + validação da zona BIND9). A instalação pelo repositório da Oracle em si não pôde ser executada no ambiente de teste, que era Ubuntu, então confira essa parte na sua VM.

---

## 0. Arquitetura e variáveis

```
Cliente ──(1) DNS──▶ BIND9 :53        tarefas.lab.internal → 192.168.56.10
Cliente ──(2) HTTP─▶ Apache :80       vhost FRONTEND (proxy reverso)
                         │ ProxyPass
                         ▼
                     Apache 127.0.0.1:8080   vhost BACKEND (PHP)
                         │ mysqli via socket UNIX (host "localhost")
                         ▼
                     MySQL 8.4 LTS           bind 127.0.0.1 (porta 3306 NÃO exposta)
```

| Variável | Valor usado neste roteiro | Onde trocar |
|---|---|---|
| IP da VM | `192.168.56.10` | `infra/bind9/db.lab.internal` |
| Domínio / site | `lab.internal` / `tarefas.lab.internal` | `infra/apache/*.conf`, `infra/bind9/*` |
| Porta do backend | `8080` (somente loopback) | `tarefas-backend.conf`, `tarefas-frontend.conf` |
| Banco / usuário da app | `lista_tarefas` / `app_tarefas` | `scripts/configurar_banco.sh` |
| Docroot | `/var/www/lista-tarefas/public` | `tarefas-backend.conf` |

> Se o seu proxy já usa outro domínio, IP ou porta, mude só a tabela acima. O MySQL não passa pelo proxy nem pelo DNS: o proxy reverso só encaminha HTTP.

Para trocar o domínio em todos os arquivos de uma vez:
```bash
sed -i 's/lab\.internal/SEUDOMINIO.exemplo/g' infra/apache/*.conf infra/bind9/*
```

---

## 1. O que mudou em relação ao roteiro original

| Roteiro original | Adaptação | Motivo |
|---|---|---|
| Slide 15: escolher `mysql-8.0` | Escolher **`mysql-8.4-lts`** (padrão do menu) | MySQL 8.0 não é suportado no Debian 13; os pacotes para trixie são 8.4 LTS e 9.7 LTS. |
| Slides 9 e 13: `mysql-apt-config_0.8.36-1` via `wget http://` | Baixar a versão **vigente** em <https://dev.mysql.com/downloads/repo/apt/> (ex.: `0.8.40-1`) por **HTTPS** e instalar com `apt install ./arquivo.deb` | O nome do arquivo muda a cada poucos meses; `apt install ./` resolve dependências. |
| Slide 12: `apt install gnupg2` | `apt install gnupg` | `gnupg2` é só pacote de transição. |
| Slides 6 a 18: `sudo ...` | Instalar o `sudo` antes, se for Debian mínimo | A instalação mínima do Debian pode não trazer `sudo`. |
| Slide 18: `apt install mysql-server` | Idem, **após** configurar o repositório | No Debian, sem o repositório da Oracle, `default-mysql-server` instala **MariaDB**. |
| Slide 19: senha do root com 8 caracteres | **12+ caracteres**, maiúsculas, minúsculas, número e símbolo | Será exigida a política STRONG logo depois (slide 24). |
| Slide 20: "Use Strong Password Encryption" | Se a tela **não** aparecer, siga em frente | No 8.4 o `caching_sha2_password` já é o padrão. |
| Slide 29: `-u` "forçar a pedir o usuário" | `-u` **informa** o usuário; `-p` **pede** a senha | Correção conceitual. |
| Projeto: `root` sem senha em `conexao.php` | Usuário **`app_tarefas`** só com SELECT/INSERT/UPDATE/DELETE; senha em `/etc/lista-tarefas/config.php` | Menor privilégio; combina com "Disallow root login remotely". |
| Projeto: um único `tarefas.sql` | Quatro scripts numerados + `verificar.sql` | Cada etapa do roteiro vira um arquivo. |
| (novo) | `bind-address = 127.0.0.1` | Garante que o banco só atenda localmente. |

---

## 2. Preparar o Debian 13 (roteiro: 1º passo)

```bash
# Como root, somente se o sudo não existir:
su -
apt update && apt install -y sudo
usermod -aG sudo SEU_USUARIO      # saia e entre de novo na sessão

# Como usuário normal:
sudo apt update
sudo apt upgrade -y
sudo apt install -y curl ca-certificates gnupg git
```

> O repositório MySQL da Oracle para Debian 13 só publica pacotes **amd64**. Confira com `dpkg --print-architecture`.

---

## 3. Repositório oficial e instalação do MySQL (roteiro: 2º a 4º passos)

### 3.1 Verificar o gnupg (3º passo)
```bash
dpkg -l gnupg          # linha começando com "ii" = instalado e configurado
```

### 3.2 Baixar e registrar o repositório (2º e 4º passos)
Abra <https://dev.mysql.com/downloads/repo/apt/>, veja o nome atual do pacote e ajuste a versão:
```bash
curl -fLO https://dev.mysql.com/get/mysql-apt-config_0.8.40-1_all.deb
sudo apt install ./mysql-apt-config_0.8.40-1_all.deb
```
Na tela azul:
1. Mantenha **MySQL Server & Cluster** e confirme que mostra **`mysql-8.4-lts`**. (Para usar a série 9.7 LTS, escolha essa opção na lista.)
2. Navegue com **SETA PARA BAIXO** até **OK** e pressione **ENTER**.

```bash
sudo apt update
apt-cache policy mysql-server      # o "Candidate" deve vir de repo.mysql.com ... trixie/mysql-8.4-lts
```
Se aparecer "no installation candidate", reabra o menu com `sudo dpkg-reconfigure mysql-apt-config`, selecione a série e rode `sudo apt update` de novo.

### 3.3 Instalar o servidor
```bash
sudo apt install -y mysql-server
```
Quando pedir, defina a **senha do root do MySQL** (12+ caracteres). Anote-a em um gerenciador de senhas.

---

## 4. Instalação segura (roteiro: 5º passo)

```bash
sudo mysql_secure_installation
```

| Pergunta | Resposta |
|---|---|
| Senha do root | a definida na instalação |
| Setup **VALIDATE PASSWORD** component? | **Yes** |
| Nível da política (0 LOW, 1 MEDIUM, 2 STRONG) | **2** |
| Change the password for root? | **No** |
| Remove anonymous users? | **Yes** |
| Disallow root login remotely? | **Yes** |
| Remove test database and access to it? | **Yes** |
| Reload privilege tables now? | **Yes** |

---

## 5. Serviço, acesso local e comandos básicos

### 5.1 Serviço (slide 28)
```bash
sudo systemctl enable mysql
sudo systemctl start mysql
sudo systemctl status mysql
```

### 5.2 Restringir o MySQL ao localhost (novo)
```bash
sudo cp infra/mysql/99-lista-tarefas.cnf /etc/mysql/mysql.conf.d/
sudo systemctl restart mysql
sudo ss -ltnp | grep -E ':(3306|33060)\b'     # deve mostrar apenas 127.0.0.1
```

### 5.3 Entrar e comandos do roteiro (slides 29 a 32)
```bash
mysql -u root -p          # -u = usuário, -p = pedir a senha
```
```sql
SHOW DATABASES;                  -- listar bancos
CREATE DATABASE nome_do_banco;   -- criar
USE nome_do_banco;               -- alternar
SELECT DATABASE();               -- confirmar o banco selecionado
QUIT;                            -- sair
```

---

## 6. Apache + PHP (se ainda não estiverem instalados)

```bash
sudo apt install -y apache2 php libapache2-mod-php php-mysql
php -v
php -m | grep -i mysqli          # deve listar "mysqli"
```
O pacote `libapache2-mod-php` ativa o MPM `prefork` automaticamente. No Debian 13 o PHP é o 8.4.

---

## 7. Implantar o projeto

```bash
git clone https://github.com/Lucival-Projetos/lista-tarefas-apache.git
cd lista-tarefas-apache
git checkout reestruturacao-mysql          # ou main, depois do merge

sudo install -d -m 755 /var/www/lista-tarefas
sudo cp -r app public /var/www/lista-tarefas/
sudo find /var/www/lista-tarefas -type d -exec chmod 755 {} +
sudo find /var/www/lista-tarefas -type f -exec chmod 644 {} +
```
Somente `public/` fica exposto na web. `app/` (código da conexão) e as credenciais (`/etc/lista-tarefas/`) ficam fora do DocumentRoot.

---

## 8. Criar o banco e o usuário da aplicação

### Opção A: automática (recomendada)
```bash
sudo ./scripts/configurar_banco.sh
```
O script pede a senha do root do MySQL e então:
1. cria o banco (`01_criar_banco.sql`) e as tabelas (`02_schema.sql`);
2. cria `app_tarefas@localhost` com senha forte gerada aleatoriamente e permissões só de `SELECT, INSERT, UPDATE, DELETE`;
3. insere dados de exemplo apenas se a tabela estiver vazia (`CARREGAR_DADOS=0` desativa);
4. grava `/etc/lista-tarefas/config.php` (`root:www-data`, modo `640`);
5. testa o login do usuário da aplicação.

Reexecutar o script é seguro e **gira a senha** do `app_tarefas`.

### Opção B: manual (para acompanhar passo a passo)
```bash
mysql --default-character-set=utf8mb4 -u root -p < database/01_criar_banco.sql
mysql --default-character-set=utf8mb4 -u root -p < database/02_schema.sql
# edite database/03_usuario_app.sql e troque __SENHA_APP__ por uma senha STRONG
mysql --default-character-set=utf8mb4 -u root -p < database/03_usuario_app.sql
mysql --default-character-set=utf8mb4 -u root -p < database/04_dados_exemplo.sql   # opcional
# depois crie /etc/lista-tarefas/config.php a partir de config/config.exemplo.php
```

### Conferir (comandos do roteiro)
```bash
mysql -u root -p < database/verificar.sql
```

---

## 9. Apache: VirtualHost backend + proxy reverso

```bash
sudo a2enmod proxy proxy_http headers
sudo cp infra/apache/tarefas-backend.conf infra/apache/tarefas-frontend.conf /etc/apache2/sites-available/
sudo a2dissite 000-default                       # opcional
sudo a2ensite tarefas-backend tarefas-frontend
sudo apache2ctl configtest
sudo systemctl restart apache2                   # restart (não reload): há um novo "Listen"
```
- **backend** (`127.0.0.1:8080`): serve `/var/www/lista-tarefas/public` com PHP e acessa o MySQL pelo socket. Não é alcançável de fora da VM.
- **frontend** (`*:80`): recebe o nome DNS e repassa com `ProxyPass` / `ProxyPassReverse`, preservando o `Host`.
- Se o seu proxy já existe, basta apontar o `ProxyPass` dele para `http://127.0.0.1:8080/`.

---

## 10. BIND9: nome do site

```bash
sudo apt install -y bind9 bind9-utils bind9-dnsutils
sudo install -d -o root -g bind -m 755 /etc/bind/zones
sudo cp infra/bind9/db.lab.internal /etc/bind/zones/
sudo tee -a /etc/bind/named.conf.local < infra/bind9/named.conf.local.exemplo

sudo named-checkconf
sudo named-checkzone lab.internal /etc/bind/zones/db.lab.internal
sudo systemctl restart bind9
dig @127.0.0.1 tarefas.lab.internal +short       # deve responder 192.168.56.10
```
- Aponte o DNS dos clientes (ou o DHCP da rede) para o IP da VM.
- A cada mudança na zona, **incremente o serial** (`AAAAMMDDnn`).
- Se o BIND9 for apenas para a rede local, confira `listen-on` e `allow-query` em `/etc/bind/named.conf.options`.
- Evite `.local` para o domínio interno: ele conflita com mDNS. Por isso o exemplo usa `lab.internal`.

---

## 11. Testes ponta a ponta

```bash
sudo ./scripts/verificar_ambiente.sh                 # ou: ... seudominio.exemplo 8080
```
Manualmente:
```bash
dig @127.0.0.1 tarefas.lab.internal +short                       # 1. DNS
curl -I -H 'Host: tarefas.lab.internal' http://127.0.0.1:8080/    # 2. backend  -> 200
curl -I http://tarefas.lab.internal/                              # 3. frontend -> 200
sudo ss -ltnp | grep 3306                                         # 4. só 127.0.0.1
```
No navegador de um cliente: `http://tarefas.lab.internal/`, depois crie, edite e exclua uma tarefa.

---

## 12. Firewall (opcional, recomendado)

```bash
sudo apt install -y ufw
sudo ufw default deny incoming
sudo ufw allow 22/tcp
sudo ufw allow 53
sudo ufw allow 80/tcp
sudo ufw enable
sudo ufw status verbose            # 3306 e 8080 NÃO devem estar liberadas
```

---

## 13. Backup e manutenção

```bash
sudo mysqldump -u root -p --single-transaction --default-character-set=utf8mb4 lista_tarefas > backup_lista_tarefas_$(date +%F).sql
sudo systemctl restart mysql apache2 bind9
sudo journalctl -u mysql -n 50 --no-pager
sudo tail -f /var/log/apache2/tarefas-backend-error.log
```

---

## 14. Problemas comuns

| Sintoma | Causa provável | Solução |
|---|---|---|
| `Package 'mysql-server' has no installation candidate` | Repositório não aplicado ou arquitetura não amd64 | `sudo dpkg-reconfigure mysql-apt-config`, escolha `mysql-8.4-lts`, `sudo apt update`. |
| `apt` sugere instalar `mariadb-server` | Repositório da Oracle ausente | Refazer o passo 3.2. |
| Página mostra "Erro interno" (HTTP 500) | PHP não lê as credenciais ou o banco recusou | `sudo tail /var/log/apache2/tarefas-backend-error.log`; confira `ls -l /etc/lista-tarefas/config.php` (deve ser `root:www-data 640`). |
| `Access denied for user 'app_tarefas'` | Senha girada ou arquivo desatualizado | Reexecute `sudo ./scripts/configurar_banco.sh`. |
| `Permission denied` ao conectar | Diretório do socket sem permissão de leitura | `ls -ld /run/mysqld` deve ser `drwxr-xr-x`; ou use `'host' => '127.0.0.1'` no `config.php`. |
| `Call to undefined function mysqli_connect` | Falta `php-mysql` | `sudo apt install php-mysql && sudo systemctl restart apache2`. |
| 503 / `AH01114` no frontend | Backend parado ou porta errada | `curl -I http://127.0.0.1:8080/`; revise `Listen` e `ProxyPass`; use `restart`. |
| `dig` sem resposta | Zona não carregada ou serial igual | `named-checkzone`, incremente o serial, `systemctl restart bind9`. |
| Acentos errados no banco ("ConcluÃ­da") | Cliente `mysql` sem UTF-8 (locale POSIX) | Use `--default-character-set=utf8mb4`; os scripts do projeto já incluem `SET NAMES utf8mb4`. |
| `ERROR 1819 ... does not satisfy the current policy` | Senha fraca para a política STRONG | Use 12+ caracteres com maiúscula, minúscula, número e símbolo. |

---

## 15. Checklist final

- [ ] `dpkg -l gnupg` mostra `ii`
- [ ] `apt-cache policy mysql-server` aponta para `trixie/mysql-8.4-lts`
- [ ] `mysql_secure_installation` concluído (STRONG, sem anônimos, sem root remoto, sem banco de teste)
- [ ] `systemctl status mysql` = active (running) e `enable` ativo
- [ ] MySQL escutando apenas em `127.0.0.1`
- [ ] `app_tarefas` criado com SELECT/INSERT/UPDATE/DELETE em `lista_tarefas`
- [ ] `/etc/lista-tarefas/config.php` com `root:www-data` e modo `640`
- [ ] `php -m` lista `mysqli`
- [ ] Backend em `127.0.0.1:8080` e frontend em `:80` respondendo 200
- [ ] `dig` resolve `tarefas.lab.internal`
- [ ] CRUD funcionando pelo navegador
- [ ] Portas 3306 e 8080 fechadas no firewall
