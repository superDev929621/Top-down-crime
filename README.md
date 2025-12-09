# GTA Like Template for Godot 4.4

A complete third-person action game template built with Godot 4.4, featuring melee and ranged combat, enemy AI, health systems, and a full UI implementation. Enemies can spawn around the player at random and run towards the player in order to attack.
Human scene has the following animations available:
air_jump, air_jump_anticipation, air_land, dash, fight_idle, fight_kick, fight_punch, idle, idle_to_fight, run
Human has the following states to trigger different animations in func transition_to:
enum States {IDLE, RUN, AIR, LAND, FIGHT_PUNCH}

## 🎮 Controls

### Keyboard Controls
- **Movement**: WASD keys
- **Camera**: Mouse movement
- **Jump**: Space
- **Sprint**: Left Shift
- **Melee Attack**: F
- **Ranged Attack**: Left Mouse Button
- **Aim**: Right Mouse Button (placeholder)
- **Interact**: E (placeholder)
- **Reload**: R (placeholder)
- **Pause**: Escape

### Controller Support
- **Movement**: Left Stick
- **Camera**: Right Stick
- **Jump**: A Button (Xbox) / X Button (PlayStation)
- **Sprint**: L3 (Left Stick Click)
- **Melee Attack**: B Button (Xbox) / Circle Button (PlayStation)
- **Ranged Attack**: RT (Right Trigger)
- **Aim**: LT (Left Trigger)
- **Interact**: Y Button (Xbox) / Triangle Button (PlayStation)
- **Reload**: X Button (Xbox) / Square Button (PlayStation)
- **Pause**: Start/Menu Button

## 📁 Project Structure

```
template/
├── scenes/               # Scene files (.tscn)
│   ├── Main.tscn        # Main game scene with environment
│   ├── Player.tscn      # Player character scene
│   ├── Enemy.tscn       # Enemy character scene
│   │   ├── human        # Contains human 3D character scene and related assets.
│   │   │   ├── Azul.material    # Customizes character's appearance like colors, etc.
│   │   │   ├── Blanco.material  # Customizes character's appearance like colors, etc.
│   │   │   ├── human_animation_player.tscn # Contains all animations tracks tied to skeleton.
│   │   │   ├── human_mesh.tres  # Contains 3D mesh.
│   │   │   ├── human_skin.tres  # Contains skin.
│   │   │   ├── human.gd
│   │   │   ├── human.tscn       # Main human 3D character scene
│   │   │   └── Negro.material   # Customizes character's appearance like colors, etc.
│   ├── Bullet.tscn      # Projectile scene
│   └── UI.tscn          # Complete UI scene (HUD + Pause Menu)
│
├── scripts/             # GDScript files
│   ├── Player.gd        # Player controller script
│   ├── Enemy.gd         # Enemy AI script
│   ├── Bullet.gd        # Projectile behavior
│   ├── EnemySpawner.gd  # Enemy spawning system
│   │
│   ├── components/      # Reusable components
│   │   └── Health.gd    # Health component with signals
│   │
│   └── ui/              # UI scripts
│       ├── HUD.gd       # Heads-up display
│       └── PauseMenu.gd # Pause/Settings menu
│
├── project.godot        # Project configuration
├── icon.png             # Project icon
└── README.md            # This file
```

## 🎯 Core Systems

### 1. Player System (`Player.gd`)
The player controller implements third-person movement with the following features:

**Movement & Camera:**
- Smooth WASD/stick movement relative to camera direction
- Mouse/stick camera rotation with vertical limits
- Sprint system (1.6x speed multiplier)
- Jump with ground detection via RayCast3D
- SpringArm3D camera system preventing wall clipping

**Combat:**
- **Melee Attack**: Forward punch with fight_punch animation
  - 25 damage per hit
  - 0.5 second cooldown
  - Hitbox positioned at z=-1.2 (in front)
  - Visual feedback with mesh scaling
- **Ranged Attack**: Yellow sphere projectiles
  - 10 damage per bullet
  - 0.3 second fire rate
  - Bullets spawn at chest height
  - Recoil animation feedback

### 2. Enemy System (`Enemy.gd`)
Basic enemy AI with chase and attack behavior:

- **Detection Range**: 10 units
- **Chase Speed**: 4.5 units/second
- **Attack Range**: 2 units
- **Attack Damage**: 15 per hit
- **Health**: 50 HP
- Automatically finds and chases player
- Visual feedback when taking damage (red flash)

### 3. Health Component (`Health.gd`)
Reusable health system with signals:

```gdscript
# Signals
signal health_changed(old_value, new_value)
signal damage_taken(amount)
signal healed(amount)
signal died()

# Properties
@export var max_health: float = 100.0
@export var current_health: float = 100.0
```

### 4. Enemy Spawner (`EnemySpawner.gd`)
Automatic enemy spawning system:

- **Spawn Interval**: 3-5 seconds (configurable)
- **Max Enemies**: 5-10 (configurable)
- **Spawn Radius**: 8-15 units from player
- Cleans up dead enemies automatically
- Can be enabled/disabled dynamically

### 5. Projectile System (`Bullet.gd`)
Physics-based projectile with:

- **Speed**: 20 units/second
- **Lifetime**: 3 seconds
- **Damage**: 10 per hit
- Collision detection with enemies and world
- Optional gravity effect
- Glowing yellow appearance with light emission

### 6. UI System

**HUD (`HUD.gd`):**
- Health bar with color coding (green/yellow/red)
- Ammo counter (placeholder)
- Score display
- Enemy count tracker
- Message system for notifications

**Pause Menu (`PauseMenu.gd`):**
- Resume/Settings/Quit options
- Volume controls (Master/SFX/Music)
- Mouse sensitivity adjustment
- Process mode allows UI during pause

## 🔧 Implementation Details

### Physics Layers
The project uses 4 collision layers:
1. **World** (Layer 1): Ground and static objects
2. **Player** (Layer 2): Player character
3. **Enemy** (Layer 3): Enemy characters
4. **Hitbox** (Layer 4): Melee attack areas
5. **Projectile** (Layer 5): Bullets
