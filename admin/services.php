<?php
$pageTitle = 'Services';
require_once __DIR__ . '/../includes/auth_guard.php';
requireRole('admin');

$stmt = $pdo->query('SELECT name, price FROM services ORDER BY name');
$services = $stmt->fetchAll();

require_once __DIR__ . '/../includes/header.php';

?>


<h1 class="h3 mb-4">Services and Prices</h1>

<table class="table bg-white">
    <tr>
        <th>Service</th>
        <th>Price</th>
    </tr>
    <?php foreach ($services as $service): ?>
        <tr>
            <td>
                <?= htmlspecialchars($service['name']) ?>
            </td>
            <td>$
                <?= number_format($service['price'], 2) ?>
            </td>
        </tr>
    <?php endforeach; ?>
</table>

<?php require_once __DIR__ . '/../includes/footer.php'; ?>