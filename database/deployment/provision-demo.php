<?php
declare(strict_types=1);
namespace PawCare\Deploy;

if (PHP_SAPI !== 'cli') { http_response_code(404); exit; }
ini_set('display_errors', '0');
ini_set('log_errors', '0');
define('PAWCARE_DEPLOY_CLI', true);
require __DIR__.'/operations.php';
require __DIR__.'/fresh.php';

try {
    $target = $argv[1] ?? '';
    demand($argc === 3 && in_array($target, ['pawcare_v2', LAB], true)
        && getenv('PAWCARE_FRESH_TARGET', true) === $target
        && getenv('PAWCARE_DB_TARGET', true) === $target
        && getenv('PAWCARE_DB_MODE', true) === 'migrated'
        && preg_match('/^[1-9]$/D', $argv[2]), 'demo-target');
    $id = (int)$argv[2];
    $secret = (string)getenv('PAWCARE_DEMO_PASSWORD', true);
    putenv('PAWCARE_DEMO_PASSWORD');
    demand(preg_match('/^[!-~]{20,64}$/D', $secret) === 1, 'demo-password');
    foreach (['PAWCARE_OPERATOR_SECRET','PAWCARE_DB_SECRET','PAWCARE_CL10_REVIEW_SECRET'] as $key) {
        demand($secret !== getenv($key, true), 'distinct-password');
    }
    $hash = password_hash($secret, PASSWORD_DEFAULT);
    unset($secret);
    $db = operator($target);
    verifyFresh($db, $target, [
        'app'=>(string)getenv('PAWCARE_DB_SECRET', true),
        'review'=>(string)getenv('PAWCARE_CL10_REVIEW_SECRET', true),
    ]);
    $role = match ($id) { 1=>'admin', 2,3,5=>'vet', default=>'customer' };
    $db->beginTransaction();
    $update = sql($db, "UPDATE users SET password_hash=?
        WHERE user_id=? AND BINARY email=? AND role=? AND status='active'
        AND BINARY password_hash='!disabled-demo!'", [$hash,$id,"demo$id@example.invalid",$role]);
    demand($update->rowCount() === 1, 'not-unprovisioned');
    $db->commit();
    echo "Provisioned demo account $id.\n";
} catch (\Throwable $e) {
    if (isset($db) && $db->inTransaction()) $db->rollBack();
    fwrite(STDERR, "Demo provisioning refused. Check fresh installation, account and inputs.\n");
    exit(1);
}
