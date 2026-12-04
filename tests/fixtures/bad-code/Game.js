const apiKey = "sk_live_51H8xYzAbCdEfGhIjKlMnOp";
function update(dt) {
    player.x += speed * dt;
    const roll = Math.random();
    const list = new List();
    items.Where(i => i.active).ToList().forEach(spawn);
    Debug.Log("frame " + frameCount);
    if (isJumping && isAttacking && isDead) { /* bad */ }
    if (Input.GetKey(KeyCode.Space)) jump();
}
