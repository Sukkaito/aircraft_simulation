import QtQuick
import QtQuick3D

Node {
    id: node1

    // Resources
    Texture {
        id: texture_png_texture5
        objectName: "texture.png"
        source: "maps/texture.png"
    }
    PrincipledMaterial {
        id: teker_demir_material4
        objectName: "teker-demir"
        baseColor: "#ffa3a3a3"
        baseColorMap: texture_png_texture5
        indexOfRefraction: 1
    }
    PrincipledMaterial {
        id: texture_png_texture4
        objectName: "cam"
        baseColor: "#ffa3a3a3"
        indexOfRefraction: 1
    }
    PrincipledMaterial {
        id: motor_ic_material7
        objectName: "motor_ic"
        baseColor: "#ff000000"
        indexOfRefraction: 1
    }

    // Nodes:
    Node {
        id: airbus_A310_obj2
        objectName: "Airbus_A310.obj"
        Model {
            id: node0
            objectName: "plane_Cylinder.004_Cylinder.009"
            source: "meshes/plane_Cylinder_004_Cylinder_009_mesh8.mesh"
            materials: [
                teker_demir_material4,
                texture_png_texture4,
                texture_png_texture4,
                texture_png_texture4,
                texture_png_texture4,
                motor_ic_material7,
                texture_png_texture4,
                texture_png_texture4,
                texture_png_texture4
            ]
        }
    }

    // Animations:
}
