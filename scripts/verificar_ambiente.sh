#!/usr/bin/env bash
# Diagnóstico ponta a ponta: BIND9 -> Apache (proxy) -> Apache (PHP) -> MySQL.
# Uso: sudo ./scripts/verificar_ambiente.sh [dominio] [porta_backend]
DOMINIO="${1:-tarefas.lab.internal}"
PORTA="${2:-8080}"
CONFIG_FILE="${CONFIG_FILE:-/etc/lista-tarefas/config.php}"
falhas=0
ok()   { printf '  [ OK ] %s\n' "$1"; }
erro() { printf '  [FALHA] %s\n' "$1"; falhas=$((falhas+1)); }
checa() { if eval "$2" >/dev/null 2>&1; then ok "$1"; else erro "$1"; fi; }

echo "Serviços"
checa "mysql ativo"   "systemctl is-active --quiet mysql"
checa "apache2 ativo" "systemctl is-active --quiet apache2"
checa "bind9 ativo"   "systemctl is-active --quiet bind9"

echo "MySQL"
checa "3306 escutando somente em 127.0.0.1" \
      "ss -H -ltn 'sport = :3306' | awk '{print \$4}' | grep -qx '127.0.0.1:3306' && ! ss -H -ltn 'sport = :3306' | awk '{print \$4}' | grep -Eq '^(0\\.0\\.0\\.0|\\*|\\[::\\]):3306$'"
checa "PHP com extensão mysqli" "php -m | grep -qi '^mysqli$'"
checa "app_tarefas lê a tabela tarefas" \
      "php -r '\$c=require \"$CONFIG_FILE\"; \$m=new mysqli(\$c[\"host\"],\$c[\"usuario\"],\$c[\"senha\"],\$c[\"banco\"]); \$m->query(\"SELECT COUNT(*) FROM tarefas\");'"

echo "Apache"
checa "configuração válida (apache2ctl configtest)" "apache2ctl configtest"
checa "backend responde em 127.0.0.1:$PORTA" \
      "[ \"\$(curl -s -o /dev/null -w '%{http_code}' -H 'Host: $DOMINIO' http://127.0.0.1:$PORTA/)\" = 200 ]"
checa "frontend (proxy) responde em :80 com Host $DOMINIO" \
      "[ \"\$(curl -s -o /dev/null -w '%{http_code}' -H 'Host: $DOMINIO' http://127.0.0.1/)\" = 200 ]"

echo "DNS"
checa "BIND9 resolve $DOMINIO" "dig +short +time=2 +tries=1 @127.0.0.1 $DOMINIO A | grep -Eq '^[0-9]+(\\.[0-9]+){3}\$'"

echo
if [ "$falhas" -eq 0 ]; then echo "Tudo certo."; else echo "$falhas verificação(ões) falharam."; exit 1; fi
