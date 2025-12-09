# Third-Person Action Brawler Template for Godot 4.4

A complete third-person action game template built with Godot 4.4, featuring melee and ranged combat, enemy AI, health systems, and a full UI implementation. This template serves as a foundation for building action games with placeholder assets (cubes and spheres) that can be easily replaced with custom models.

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
├── icon.svg            # Project icon
└── README.md           # This file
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
- **Melee Attack**: Forward punch with lunge animation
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

### Node Structure

**Player Scene Tree:**
```
Player (CharacterBody3D)
├── CollisionShape3D (Capsule)
├── MeshInstance3D (Capsule mesh)
├── SpringArm3D
│   └── Camera3D
├── GroundRay (RayCast3D)
├── MeleeHitbox (Area3D)
│   └── CollisionShape3D
└── Health (Node)
```

**Enemy Scene Tree:**
```
Enemy (CharacterBody3D)
├── CollisionShape3D (Box)
├── MeshInstance3D (Box mesh)
├── AttackArea (Area3D)
│   └── CollisionShape3D
└── Health (Node)
```

### Coordinate System Notes
- Godot uses Y-up coordinate system
- **Negative Z (-Z) is forward**
- Player facing direction: `-transform.basis.z`
- Gravity: 15.0 units/second²

## 🚀 Getting Started

1. **Open in Godot 4.4**
   ```bash
   # Clone the repository
   git clone [repository-url]
   
   # Open Godot and import the project
   ```

2. **Run the Game**
   - Press F5 or click the Play button
   - Main scene is automatically set

3. **Customize**
   - Replace placeholder meshes with custom models
   - Adjust combat values in Inspector
   - Modify spawn rates and enemy counts
   - Add custom animations

## 🎨 Customization Points

### Easy Modifications
- **Player Stats**: Adjust speed, jump height, damage in Inspector
- **Enemy Behavior**: Modify detection range, speed, damage
- **Spawn Settings**: Change spawn interval and max enemies
- **UI Colors**: Edit health bar colors in HUD.gd
- **Controls**: Modify InputMap in Project Settings

### Visual Customization
- **Player**: Blue capsule → Replace MeshInstance3D
- **Enemy**: Red cube → Replace with custom model
- **Bullet**: Yellow sphere → Modify Bullet.tscn
- **Environment**: Gray platform → Expand Main.tscn

## 🔮 Future Improvements

### Combat Enhancements
- [ ] Combo system for melee attacks
- [ ] Different weapon types
- [ ] Dodge/roll mechanic
- [ ] Block/parry system
- [ ] Area-of-effect attacks
- [ ] Ammunition system for ranged attacks

### Enemy Improvements
- [ ] Multiple enemy types
- [ ] Patrol behavior when not chasing
- [ ] Group AI coordination
- [ ] Ranged enemy variants
- [ ] Boss enemies with phases

### Player Features
- [ ] Character stats (strength, agility, etc.)
- [ ] Inventory system
- [ ] Equipment/weapon switching
- [ ] Skill tree/upgrades
- [ ] Save/load system

### Visual Polish
- [ ] Particle effects for attacks
- [ ] Hit impact effects
- [ ] Death animations
- [ ] Damage numbers
- [ ] Trail effects for projectiles
- [ ] Screen shake on impact

### Level Design
- [ ] Multiple levels/arenas
- [ ] Environmental hazards
- [ ] Destructible objects
- [ ] Pickups (health, ammo, power-ups)
- [ ] Objective system

### Audio
- [ ] Sound effects for all actions
- [ ] Background music
- [ ] Dynamic audio based on combat
- [ ] Voice lines/grunts
- [ ] Spatial audio for enemies

### Performance
- [ ] Object pooling for bullets
- [ ] LOD system for enemies
- [ ] Occlusion culling
- [ ] Optimization for mobile platforms

## 🐛 Known Issues & Limitations

1. **Melee Detection**: Currently uses simple Area3D collision
2. **Enemy Stacking**: Enemies can overlap each other
3. **No Animation**: Using tweens instead of AnimationPlayer
4. **Basic AI**: Enemies only chase, no advanced tactics
5. **Placeholder UI**: Basic functionality, needs polish

## 📝 Best Practices Used

- **Component-based architecture** (Health component)
- **Signal-driven communication** between systems
- **Scene inheritance** for reusable elements
- **Export variables** for easy Inspector tweaking
- **Proper collision layers** for performance
- **Input action mapping** for remappable controls

## 🤝 Contributing

This is a template project meant for learning and modification. Feel free to:
- Fork and create your own game
- Submit improvements via pull requests
- Report bugs or suggest features
- Share your modifications with the community

## 📜 License

This template is provided as-is for educational and commercial use. No attribution required, but appreciated.

## 🙏 Acknowledgments

Built with Godot 4.4 - The open-source game engine
Created as a learning resource for the Godot community

---

**Happy Game Development!** 🎮✨
