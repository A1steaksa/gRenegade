# The Goal

The goal is to recreate the HUD from Command & Conquer: Renegade as completely as possible in Garry's Mod by porting the relevant portions of the original game's source code to Lua.

# File List

The core of the HUD lives in `Code/Combat/hud.cpp/h` which depends on:

<details>
    <summary>
        Files to be fully or partially ported to Lua
    </summary>

## Status Legend

| Order | Status           | Meaning                                                                                               |
| ----- | ---------------- | ----------------------------------------------------------------------------------------------------- |
| 1     | 🚫 Not Started  | No file has been created yet                                                                          |
| 2     | 📄 Created      | A file has been created, but it is missing some or all aspects of being stubbed                       |
| 3     | 🪛 Stubbed      | The file contains class setup and placeholders for all of the original code's functions and variables |
| 4     | 🚗 In Use       | Some of the functions or variables are filled in and are actively used by other files                 |
| 5     | 🥇 Fully Ported | Every function has been filled in and no placeholders remain                                          |
| 5     | 🥇 Good Enough  | All functions that are known to be necessary are ported or replaced                                   |

## File Statuses

*Note: This list is not exhaustive and will be added to as new dependencies are found.*

### WW3d2

| C++ File Path (Excluding .h/.cpp) | C++ Class             | Lua File Path                     | Static Lua Class | Status           |
| --------------------------------- | --------------------- | --------------------------------- | ---------------- | ---------------- |
| Code/ww3d2/font3d                 | Font3DInstanceClass   | code/ww3d2/font-3d.lua            | Font3d           | 🥇 Fully Ported |
| Code/ww3d2/font3d                 | Font3DDataClass       | code/ww3d2/font-3d-data.lua       | Font3dData       | 🥇 Good Enough  |
| Code/ww3d2/shader                 | ShaderClass           | code/ww3d2/shader.lua             | Shader           | 📄 Created      |
| Code/ww3d2/render2d               | Render2DClass         | code/ww3d2/render-2d.lua          | Render2d         | 🚗 In Use       |
| Code/ww3d2/texture                |                       |                                   |                  | 🚫 Not Started  |
| Code/ww3d2/render2dsentence       | FontCharsClass        | code/ww3d2/font-chars.lua         | FontChars        | 🪛 Stubbed      |

### Combat

| C++ File Path (Excluding .h/.cpp) | C++ Class | Lua File Path | Static Lua Class | Status          |
| --------------------------------- | --------- | ------------- | ---------------- | --------------- |
| Code/Combat/assets                |           |               |                  | 🚫 Not Started |
| Code/Combat/combat                |           |               |                  | 🚫 Not Started |
| Code/Combat/soldier               |           |               |                  | 🚫 Not Started |
| Code/Combat/ccamera               |           |               |                  | 🚫 Not Started |
| Code/Combat/vehicle               |           |               |                  | 🚫 Not Started |
| Code/Combat/weapons               |           |               |                  | 🚫 Not Started |
| Code/Combat/radar                 |           |               |                  | 🚫 Not Started |
| Code/Combat/hudinfo               |           |               |                  | 🚫 Not Started |
| Code/Combat/globalsettings        |           |               |                  | 📄 Created     |
| Code/Combat/playerdata            |           |               |                  | 🚫 Not Started |
| Code/Combat/playertype            |           |               |                  | 🚫 Not Started |
| Code/Combat/sniper                |           |               |                  | 🚫 Not Started |
| Code/Combat/input                 |           |               |                  | 🚫 Not Started |
| Code/Combat/building              |           |               |                  | 🚫 Not Started |
| Code/Combat/objectives            |           |               |                  | 🚫 Not Started |
| Code/Combat/weaponbag             |           |               |                  | 🚫 Not Started |
| Code/Combat/string_ids            |           |               |                  | 🚫 Not Started |
| Code/Combat/gametype              |           |               |                  | 🚫 Not Started |

### WWUI

| C++ File Path (Excluding .h/.cpp) | C++ Class     | Lua File Path               | Static Lua Class | Status     |
| --------------------------------- | ------------- | --------------------------- | ---------------- | ---------- |
| Code/wwui/stylemgr                | StyleMgrClass | code/wwui/style-manager.lua | StyleManager     | 🚗 In Use |

### WWMath

| C++ File Path (Excluding .h/.cpp) | C++ Class | Lua File Path | Static Lua Class | Status           |
| --------------------------------- | --------- | ------------- | ---------------- | ---------------- |
| Code/WWMath/rect                  |           |               |                  | 🥇 Fully Ported |

### WWTranslateDb

| C++ File Path (Excluding .h/.cpp) | C++ Class | Lua File Path | Static Lua Class | Status      |
| --------------------------------- | --------- | ------------- | ---------------- | ----------- |
| Code/wwtranslatedb/translatedb    |           |               |                  | 📄 Created |

### WWPhys

| C++ File Path (Excluding .h/.cpp) | C++ Class | Lua File Path | Static Lua Class | Status          |
| --------------------------------- | --------- | ------------- | ---------------- | --------------- |
| Code/wwphys/phys                  |           |               |                  | 🚫 Not Started |

</details>


# Breaking the HUD down

The HUD is made up of a few discrete sections within `Code/Combat/hud.cpp`:

* Powerup Notification Feed
* Weapon Info
* HUD Help Text
* Weapon Chart Display
* Damage Indicator
* Target Display
* Objective Display
* Info Display
* Reticles

## Powerup Notification Feed

[Original code available here](https://github.com/A1steaksa/CnC_Renegade/blob/d0e4fde48468faee2ea84e35c21874647a5bbded/Code/Combat/hud.cpp#L280-L569)

Two vertical lists of recently acquired items and objectives on the left and right edges of the screen.

<details>
    <summary>
        View Details
    </summary>

![Pointing out the location of the powerup lists](https://github.com/user-attachments/assets/9e28d522-89e5-481c-bca1-4f8dd292469a)

Up to 5 icons 
    ([`MAX_ICONS`](https://github.com/A1steaksa/CnC_Renegade/blob/d0e4fde48468faee2ea84e35c21874647a5bbded/Code/Combat/hud.cpp#L310))
can be displayed on a list at any given time.  When an item has been visible for 6 seconds 
    ([`POWERUP_TIME`](https://github.com/A1steaksa/CnC_Renegade/blob/d0e4fde48468faee2ea84e35c21874647a5bbded/Code/Combat/hud.cpp#L311))
, its opacity begins to fade and all icons above it slide downward to replace it.

The left list contains notifications of new objectives, health and armor upgrades, and map visibility updates.

The right list contains health, armor, weapon, and ammo pickup notifications.

Each list item is comprised of:
* The name of the item or objective that was acquired
* A numerical quantity called "number" or "count" in the original code. (Visible on the right list only)
* The icon for the item or objective called "texture" in the original code. (Vertex colored green on the right list)

![Pointing out the elements of a powerup list element](https://github.com/user-attachments/assets/6186098f-0853-4b5e-a6db-287906a768e1)

</details>

## Weapon Info

[Original code available here](https://github.com/A1steaksa/CnC_Renegade/blob/d0e4fde48468faee2ea84e35c21874647a5bbded/Code/Combat/hud.cpp#L572-L963)

Displays the currently equipped weapon and its ammo.

<details>
    <summary>
        View Details
    </summary>

![Pointing out the location of the weapon info display](https://github.com/user-attachments/assets/ba450c1f-96fc-42b5-a653-ca17658dcdc4)

The elements of the weapon info display are:
* The green icon for the currently equipped weapon
* The name of the weapon
* The amount of ammo remaining in the weapon
* The amount of ammo of this weapon's type that the player has in reserve

![Pointing out the elements of the weapon info display](https://github.com/user-attachments/assets/3f2f0aec-59dc-401b-b793-e578d6606059)

</details>

## HUD Help Text

[Original code available here](https://github.com/A1steaksa/CnC_Renegade/blob/d0e4fde48468faee2ea84e35c21874647a5bbded/Code/Combat/hud.cpp#L593-L697)

Green help text that appears slightly above the center of the screen to inform the player of information that can't easily be communicated with iconography alone.

<details>
    <summary>
        View Details
    </summary>

![Pointing out the location of the help text](https://github.com/user-attachments/assets/efe4b98b-d5fa-4b14-baa0-591009d94443)

After the text has been on-screen for 2 seconds
([`HUD_HELP_TEXT_DISPLAY_TIME`](https://github.com/A1steaksa/CnC_Renegade/blob/d0e4fde48468faee2ea84e35c21874647a5bbded/Code/Combat/hud.cpp#L615)),
it begins to fade away over the course of 2 additional seconds
([`HUD_HELP_TEXT_FADE_TIME`](https://github.com/A1steaksa/CnC_Renegade/blob/d0e4fde48468faee2ea84e35c21874647a5bbded/Code/Combat/hud.cpp#L614)).

</details>

## Weapon Chart Display

[Original code available here](https://github.com/A1steaksa/CnC_Renegade/blob/d0e4fde48468faee2ea84e35c21874647a5bbded/Code/Combat/hud.cpp#L966-L1197)

Shows the weapons in the player's inventory while switching weapons to help the player navigate their inventory.

<details>
    <summary>
        View Details
    </summary>

![Pointing out the location of the weapon chart](https://github.com/user-attachments/assets/2793be57-d746-4aea-abfb-30d38f62d1db)

The elements of the weapon chart are:
* The column header (The number key the column corresponds to)
* Green icons for each weaopn (More opaque if it's the icon of the currently selected weapon)

![Pointing out the elements of the weapon chart](https://github.com/user-attachments/assets/77dbd9fb-cae3-48c4-ad25-0495b85409c9)

</details>

## Damage Indicator

[Original code available here](https://github.com/A1steaksa/CnC_Renegade/blob/d0e4fde48468faee2ea84e35c21874647a5bbded/Code/Combat/hud.cpp#L1199-L1363)

Shows the direction of incoming damage that the player receives to give them higher situational awareness.

<details>
    <summary>
        View Details
    </summary>

![Pointing out the location of the damage indicators](https://github.com/user-attachments/assets/192b286a-12b1-4020-981e-b7c44fdca8a0)
    
</details>

## Target Display

[Original code available here](https://github.com/A1steaksa/CnC_Renegade/blob/d0e4fde48468faee2ea84e35c21874647a5bbded/Code/Combat/hud.cpp#L1365-L1801)

A box drawn for several seconds around the damagable entity that was most recently looked at which provides information about that entity.

<details>
    <summary>
        View Details
    </summary>

![Pointing out the location of the target display](https://github.com/user-attachments/assets/b0a94b29-5eb5-432a-a9d1-e9fd621084bc)

The target display is made up of a few key elements:
* Chevrons that indicate the corners of a box drawn around the target, colored green, red, or white depending on if the enemy is friendly, enemy, or neutral
* The icon for the team that the target is aligned with (Nod, GDI, or Civilian)
* A segmented health bar indicating the target's current health and armor as a percentage of their total maximum health and armor
* The name of the target

![Pointing out the elements of the target display](https://github.com/user-attachments/assets/cbda4744-21fe-4226-ab07-f38ebff50c29)

</details>

## Objective Display

[Original code available here](https://github.com/A1steaksa/CnC_Renegade/blob/d0e4fde48468faee2ea84e35c21874647a5bbded/Code/Combat/hud.cpp#L1853-L2104)

Brief description

<details>
    <summary>
        View Details
    </summary>

![Pointing out the location of the objective display]()
    
</details>

## Info Display

[Original code available here](https://github.com/A1steaksa/CnC_Renegade/blob/d0e4fde48468faee2ea84e35c21874647a5bbded/Code/Combat/hud.cpp#L2106-L2716)

Brief description

<details>
    <summary>
        View Details
    </summary>

![Pointing out the location of the info display]()
    
</details>

## Reticles

[Original code available here]()

Brief description

<details>
    <summary>
        View Details
    </summary>

![Pointing out the location of the reticles]()

</details>

## A note on AI
I started (and continue) this project not because I want the final product but because I want to personally engage more deeply with a game that has been extremely influential to me and helped to create some of my fondest and most formative childhood memories.

It would entirely defeat that purpose to simply have an AI write it for me.

With that said, I **cannot** honestly claim that this project was created completely without the use of AI.
What I **can** claim is that AI use has been limited to the periphery of the project and is not a core part of my daily workflow.
It is generally my goal to use AI as little as I can in this project.

### AI Usage Disclosure
* Microsoft Copilot was used to help find information about difficult-to-search-for C++ syntax and to explain the occassional hard-to-follow snippets of C+
  * The frequency of this has decreased over the life of the project as I've become more and more familiar with C++'s syntax
* Anthropic's Claude was used to patch RobustClass to support multi-inheritance and deep inheritance
    * RobustClass was advertised as already supporting these things, but apparently only in simple situations
    * The original author appears to have lost interest in supporting the project
    * I tried myself for several days to find and fix these problems but made little headway
    * I hate the way Lua makes you do classes and making a class system was the one major underlying part of the project I really, really didn't want to do myself so I was really hoping that I would be able to use this existing library that was built specifically to mimic C++'s class system
    * I actually wrote my own class system by hand from scratch after running into these issues with the intention of migrating my existing code to it.  After more-or-less finishing that class system I realized that the benefits of it didn't really outweigh the significant effort it would take to migrate all of the existing code to it, so that class system wasn't used
* Meta's Muse Glimmer 1.5, running locally, was used to identify the root cause of a problem with inheritance that I've been struggling to understand for over a week now
  * I can't move forward until this bug is resolved and it's completely draining my will to work on the project
  * At time of writing I haven't done this yet.  I pray it can find the issue.

