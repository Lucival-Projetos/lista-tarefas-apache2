<?php
// Copie para config/config.local.php (desenvolvimento) ou deixe o script
// scripts/configurar_banco.sh gerar /etc/lista-tarefas/config.php (servidor).
return [
    'host'    => 'localhost',      // "localhost" usa o socket UNIX do MySQL
    'usuario' => 'app_tarefas',
    'senha'   => 'TROQUE_POR_UMA_SENHA_FORTE',
    'banco'   => 'lista_tarefas',
];
