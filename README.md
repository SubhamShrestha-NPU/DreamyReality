## DreamyReality -  *Why's my reality is so dreamy?*

<img src="./Assets/logo.svg" alt="DreamyReality Logo">

###### Optics Showcase of DreamyReality:
<img src="./Assets/optics.png">

<br/>
<br/>

**DreamyReality** blends realistic lighting, rich colours, and atmospheric shadows into a surreal visual experience. Every landscape feels like a dream brought to life, with vibrant illumination, cinematic depth, and soft atmospheric effects. Experience a world that looks remarkably realistic yet carries an almost magical, dreamlike beauty.

This shader pack was specifically made for the Bloxd.io game **Elsevane**, a Survial baseds, PvE game which is still under development. **Elsevane** is available to be previewed as a survial world. This works best with **January16x16** texture pack. To visit the game and watch the game environment being made from scratch follow these steps:

- **Step 1:** Open Bloxd.io
- **Step 2:** Visit the **Survival** section
- **Step 3:** At the **Lobby Name** textbox, type **elsevane**
- **Step 4:** Click the **Join** button
- **Step 5:** After joining, you maybe spawned a bit far from the main structures, so look around a bit.

Here are some showcases of our product:

###### Cave Atmosphere:
<img src="./Assets/cave.png" alt="Crystals in a dark cave, with torch in hand">

|S.no.| What to See |
|------|-------------|
| 1.   |Illumination mechanism by the crystals|
| 2.   |Nearby illumination level by the torch|
| 3.   |Distant light turning bluish on the rockk. During night with no torch around, nearby open area turns dark bluish while the distant objects and nearby closed area turn pitch black|
| 4.   |Texture of the stones around (look for coarseness in the texture)|
| 5.   |Distant area darkness. This is one of our features that makes cave diving realistic, scary. This feature is designed to be imitate **claustrophobia** in the player.|

###### Desert with hydro-optical showcase:
<img src="./Assets/desert.png">

|S.no.| What to See |
|-----|-------------|
| 1.  |Reflections on water|
| 2.  |Decolourised palm leaves from distance. It mimics the sand deposition on desert plants due to desert wind|
| 3.  |Water transparency from distance|
| 4.  |Sharpness of the shadows falling|
| 5.  | Glaze of the sand under sunlight|
| 6.  | Graininess on the sides of the sand blocks|
| 7.  | Fading of distant tree within subtle fog (fogs are less in desert due to high heat and low humidity)|

###### Night time atmosphere around lava pool:
<img src="./Assets/lava.png">

|S.no.| What to See |
|-----|-------------|
| 1.  |Radiance of lava around it|
| 2.  |Glowing cracks of the magma|
| 3.  |Blending of the warm light with the white snow around|
| 4.  |Indirect illumination (A.K.A., Global Illumination) of the trees (left side) after light bouncing off from the snow|

###### High viewpoint view demonstrating distant environment rendering and sunlight streams (moving glowing bands of sunlight falling on the ground)
<img src="./Assets/valley.png">

|S.no.| What to See |
|-----|-------------|
| 1.  |Shadow steepness increasing with increase in the slope's height|
| 2.  |Sunlight streams (moving glowing bands of sunlight falling on the ground. A.K.A. **Sun Caustics**)|
| 3.  |Distant features tinted in rainbow colours (Only visible with enough render distance)|
| 4.  |Hill cap's ice turning warm yellow, i.e. diffusing the sunlight's colour at morning|

###### Hydro-optical showcase with natural biome rendering
<img src="./Assets/water.webp">

|S.no.| What to See |
|-----|-------------|
| 1.  |Water transparency with subtle haze|
| 2.  |Under water view fixed (previously regardless of shader/texture, the under water environment appeared the same solid blue as it would with no shaders)|
| 3.  |Sparkles on the tree leaves|
| 4.  |Glowing sparkles falling from sky (hard to distinguish in static image, but is animated in real world)|
| 5.  |The shadows of the blocks of the bank penetrating through the water|

## Download

### General Method
- **Step 1:** Go to the **Releases** tab at the right side of the current webpage (if you're on a wide screen like a tablet, laptop, etc.). If you're on mobile platforms then instead of looking at your right side, just scroll down. Just where this description of our product ends, you'll find a section named **Releases**.
- **Step 2:** Click on the text with like *v***x.y.z** (like *v***1.0.0**, *v***2.3.5**, etc.) with the "**latest**" tag beside it.
- **Step 3:** On the following page scroll down and click on the `.zip` file with names like `DreamyReality_v1_0_0.zip`, `DreamyReality_v2_1_5.zip`, etc. (the last part of the file should show the same version number as the one in **Step 2**) or **read** the release note in case of any confusion
- **Step 4:** Your download will start soon

### Lazy Methods
- **Step 1:** Click [here](https://github.com/SubhamShrestha-NPU/DreamyReality/releases?q=&expanded=true)
- **Step 2:** Look for the tag **latest** (usually the first heading)
- **Step 3:** On the following page scroll down and click on the `.zip` file with names like `DreamyReality_v1_0_0.zip`, `DreamyReality_v2_1_5.zip`, etc. (the last part of the file should show the same version number) or **read** the release note in case of any confusion
- **Step 4:** Your download will start soon

### Nerd's method
> This section is for ones interested in trying out our latest features which had not been released yet. If you wanna just use the normal shaders, then **DON'T** follow this section.

> **Prerequisites:** Git 2.35+ is installed in your computer. If not, here's a tutorial for you: [Git for Kids: A Fun and Simple Explanation](https://www.youtube.com/watch?v=2nYUyP7l7zg) (Note: This links redirects you to YouTube)

- **Step 1:** Open **Command Prompt** (**Windows 10 & 11**, search `cmd` in **Start Menu**), **Terminal App** (**MacOS**, type `zsh` in **Spotlight**) or **Bash/Terminal** (**Linux**, search for an app named **Terminal** or **Bash**)
- **Step 2:** Paste this in that app (generally called `shell`, regardless of Operating Systems) and press **Enter**
```bash
git clone "https://github.com/SubhamShrestha-NPU/DreamyReality.git"
```
- **Step 3:** Paste this in the shell and press **Enter**
##### Windows 10 & 11
```cmd
explorer .
```
##### MacOS
```zsh
open .
```
##### Linux (Ubuntu, Arch, Mint, etc.)
```terminal
xdg-open .
```
- **Step 4:** A new app will open after following **Step 3**. Look in the list for a folder named **DreamyReality**. Open the folder.
- **Step 5:** Inside the folder **DreamyReality**, look for a folder named **core**
- **Step 6:** Open `Bloxd.io`, open `Settings`, then click on `Shaders`, and finally drag-and-drop the folder named **core** in the game. Click **Apply** and reload the game. You're good to go now. 

(**Note:** Don't drag-and-drop the whole **DreamyReality** folder, just drop the **core** folder)

> **CAUTION:** This loads the potentially unstable, in-development version of the shader. We don't guarantee this in-development beta version to work properly. Expect flickers, lags, and other errors. For error-free, hassle-free, best-gaming experience follow the first two methods, i.e. **General Method** and **Lazy Method**