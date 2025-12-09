# Untitled Survival Shooter - 3D Third-Person Action Game

A 3D third-person survival shooter built with Godot 4.4, featuring shooting mechanics, survival elements, enemy AI, resource management, and open-world exploration in a post-apocalyptic setting.

## 🎮 Game Concept

**Genre**: Third-Person Action Survival Shooter  
**Setting**: Post-apocalyptic Ruined City  
**Theme**: Survival horror, tragedy, redemption  
**Style**: Grim, photorealistic, muted colors  
**Writing Inspiration**: Cormac McCarthy  

## 🎯 Core Features

### Survival Mechanics
- **Ammunition System**: Limited ammo with scarcity
- **Resource Management**: Find ammo and supplies in the world
- **Health System**: Combat is dangerous, health management crucial
- **Enemy Spawning**: Dynamic threat system

### Combat Systems
- **Third-Person Shooting**: Mouse/controller aiming
- **Melee Combat**: Close-quarters fallback when ammo is scarce
- **Enemy AI**: Enemies chase and attack the player
- **Projectile Physics**: Realistic bullet behavior

### World Structure
- **Open Environment**: Explore the ruined cityscape
- **World-Based Levels**: Designed for expansion into multiple areas
- **Dynamic Spawning**: Enemies appear throughout the world

## 🎮 Controls

### Keyboard & Mouse
- **Movement**: WASD keys
- **Camera**: Mouse movement
- **Jump**: Space
- **Sprint**: Left Shift
- **Melee Attack**: F key
- **Shoot**: Left Mouse Button
- **Aim**: Right Mouse Button
- **Interact**: E key
- **Reload**: R key
- **Pause**: Escape

### Controller Support
- **Movement**: Left Stick
- **Camera**: Right Stick
- **Jump**: A Button (Xbox) / X Button (PlayStation)
- **Sprint**: L3 (Left Stick Click)
- **Melee Attack**: B Button (Xbox) / Circle Button (PlayStation)
- **Shoot**: RT (Right Trigger)
- **Aim**: LT (Left Trigger)
- **Interact**: Y Button (Xbox) / Triangle Button (PlayStation)
- **Reload**: X Button (Xbox) / Square Button (PlayStation)
- **Pause**: Start/Menu Button

## 📁 Project Structure

```
project/
├── scenes/               # Scene files
│   ├── Main.tscn        # Main game world
│   ├── Player.tscn      # Player character
│   ├── Enemy.tscn       # Enemy character
│   ├── Bullet.tscn      # Projectile
│   └── UI.tscn          # User Interface
│
├── scripts/             # GDScript files
│   ├── Player.gd        # Player controller
│   ├── Enemy.gd         # Enemy AI
│   ├── Bullet.gd        # Projectile behavior
│   ├── EnemySpawner.gd  # Spawning system
│   ├── Health.gd        # Health component
│   └── ui/
│       ├── HUD.gd       # Heads-up display
│       └── PauseMenu.gd # Pause menu
│
└── assets/              # Game assets (to be added)
```

## 🔧 Current Systems

### Player System
- Third-person movement with camera-relative controls
- Sprint and jump mechanics
- Shooting with projectile spawning
- Melee combat system
- Health management
- Ammo tracking (upcoming)

### Enemy System
- Detection and chase AI
- Attack behavior
- Health system
- Visual feedback on damage
- Dynamic spawning

### UI System
- Health bar display
- Ammo counter
- Score tracking
- Enemy count
- Pause menu with settings

## 🚀 Development Roadmap

### Phase 1: Core Mechanics ✅
- [x] Third-person movement
- [x] Camera system
- [x] Basic shooting
- [x] Melee combat
- [x] Enemy AI
- [x] Health system

### Phase 2: Survival Elements (In Progress)
- [ ] Ammunition system with limited ammo
- [ ] Ammo pickups in world
- [ ] Resource scarcity
- [ ] Survival tension mechanics
- [ ] Inventory system

### Phase 3: World Building
- [ ] Expanded environment (ruined city)
- [ ] Multiple zones/areas
- [ ] Environmental storytelling
- [ ] Atmospheric lighting
- [ ] Post-apocalyptic assets

### Phase 4: Polish & Enhancement
- [ ] Sound design
- [ ] Visual effects (muzzle flash, impacts)
- [ ] Particle systems
- [ ] UI polish
- [ ] Music and ambience

## 🎨 Art Direction

**Visual Style**: Grim, muted colors, photorealistic approach  
**Atmosphere**: Desolate, haunting, oppressive  
**Color Palette**: Grays, browns, desaturated tones  
**Lighting**: Harsh shadows, dramatic contrasts  

## 🐛 Known Issues

- Ammo system needs implementation
- World is currently a placeholder arena
- Visual assets are primitives (to be replaced)
- No sound effects yet
- Basic enemy AI (needs enhancement)

## 📝 Technical Notes

- Built with Godot 4.4.1
- Uses CharacterBody3D for characters
- RigidBody3D for projectiles
- Signal-driven architecture
- Component-based health system
- Collision layer system for physics

## 🤝 Development Status

**Status**: Early Development  
**Current Focus**: Survival mechanics and ammunition system  
**Next Steps**: Implementing resource management and world expansion  

---

**Created with Jabali Studio** 🎮
