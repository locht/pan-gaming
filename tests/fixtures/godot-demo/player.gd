extends CharacterBody2D

func _physics_process(delta):
	var rng = RandomNumberGenerator.new()
	rng.seed = 42
	velocity = Vector2(randf() * 100, 0)
	move_and_slide()
