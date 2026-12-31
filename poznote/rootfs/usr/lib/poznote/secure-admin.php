<?php

/**
 * Give the first administrator the password from standard input, but only while
 * that account still has the public default password of Poznote.
 */

declare(strict_types=1);

require_once '/var/www/html/config.php';
require_once '/var/www/html/users/db_master.php';

$password = rtrim((string)stream_get_contents(STDIN), "\n");

// Creates the database with the first administrator on a new installation
$admin = getMasterConnection()
    ->query('SELECT id, username FROM users WHERE is_admin = 1 ORDER BY id LIMIT 1')
    ->fetch(PDO::FETCH_ASSOC);

if ($admin === false) {
    fwrite(STDERR, "Poznote has no administrator\n");
    exit(1);
}

$id = (int)$admin['id'];
// Without a password of its own, an account answers to the default password
if (hasCustomPassword($id) || isPasswordLoginDisabled(['id' => $id])) {
    exit(0);
}
if (!setUserPasswordHash($id, $password) || !hasCustomPassword($id)) {
    exit(1);
}
echo "Set the password of the administrator '{$admin['username']}'\n";
