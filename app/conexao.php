<?php
/**
 * Conexão com o MySQL (mysqli).
 *
 * As credenciais NÃO ficam no código nem no diretório público. Ordem de busca:
 *   1. variável de ambiente LISTA_TAREFAS_CONFIG (caminho de um arquivo .php)
 *   2. /etc/lista-tarefas/config.php   (gerado por scripts/configurar_banco.sh)
 *   3. config/config.local.php         (somente desenvolvimento)
 *
 * A aplicação usa o usuário dedicado "app_tarefas" (SELECT/INSERT/UPDATE/DELETE
 * apenas no banco lista_tarefas) e nunca o root do MySQL.
 */
mysqli_report(MYSQLI_REPORT_ERROR | MYSQLI_REPORT_STRICT);

set_exception_handler(function (Throwable $e): void {
    error_log('[lista-tarefas] ' . $e->getMessage());
    if (!headers_sent()) {
        http_response_code(500);
    }
    echo 'Erro interno. Tente novamente mais tarde.';
    exit;
});

$candidatos = [
    getenv('LISTA_TAREFAS_CONFIG') ?: '',
    '/etc/lista-tarefas/config.php',
    __DIR__ . '/../config/config.local.php',
];

$cfg = null;
foreach ($candidatos as $arquivo) {
    if ($arquivo !== '' && is_readable($arquivo)) {
        $cfg = require $arquivo;
        break;
    }
}

if (!is_array($cfg)) {
    throw new RuntimeException('Arquivo de configuração do banco não encontrado.');
}

$conexao = new mysqli($cfg['host'], $cfg['usuario'], $cfg['senha'], $cfg['banco']);
$conexao->set_charset('utf8mb4');
unset($cfg, $candidatos, $arquivo);
