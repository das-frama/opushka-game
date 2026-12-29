#import "File_Utilities";
#import "String";

Model_ID :: #type,distinct u32;

INVALID_MODEL_ID :: cast(Model_ID) 0;
MODELS_ROOT :: "assets/models";

Model_Asset :: struct {
    path: string;
    model: Model;
    state: Asset_State = .UNLOADED;
}

Asset_Catalog :: struct {
    models: [..] Model_Asset;
}

Asset_State :: enum u8 {
    UNLOADED;
    LOADED;
    FAILED;
}

init_assets :: (catalog: *Asset_Catalog) {
    array_add(*catalog.models, .{});
}

destroy_assets :: (catalog: *Asset_Catalog) {
    for *asset, index: catalog.models {
        if index == 0 continue;

        free(asset.path);
        if asset.state == .LOADED {
            UnloadModel(asset.model);
        }
    }
    array_free(catalog.models);
}

scan_assets :: (catalog: *Asset_Catalog) -> bool {
    return visit_files(MODELS_ROOT, true, catalog, visit_model_file);
}

visit_model_file :: (info: *File_Visit_Info, catalog: *Asset_Catalog) {
    if !ends_with_nocase(info.short_name, ".glb") return;

    offset := MODELS_ROOT.count + 1;
    path := slice(info.full_name, offset, info.full_name.count - offset);
    register_model(catalog, path);
}

find_model_id :: (catalog: *Asset_Catalog, path: string) -> Model_ID {
    for catalog.models {
        if it.path == path return xx it_index;
    }

    return INVALID_MODEL_ID;
}

register_model :: (catalog: *Asset_Catalog, path: string) -> Model_ID {
    model_id := find_model_id(catalog, path);
    if model_id != INVALID_MODEL_ID return model_id;

    model_asset := Model_Asset.{
        path = clone_string(path),
    };
    model_id = xx catalog.models.count;
    array_add(*catalog.models, model_asset);

    return model_id;
}

get_model :: (ctx: *Render_Context, id: Model_ID) -> *Model {
    index := cast(int) id;
    if id == INVALID_MODEL_ID return null;

    assets := ctx.resources.assets;
    if index >= assets.models.count return null;

    model_asset := *assets.models[index];
    if model_asset.state == .LOADED return *model_asset.model;
    if model_asset.state == .FAILED return null;

    path := temp_c_string(tprint("%/%", MODELS_ROOT, model_asset.path));
    model := LoadModel(path);
    if !IsModelValid(model) {
        TraceLog(.LOG_ERROR, "Cannot load model: %s", path);
        UnloadModel(model);
        model_asset.state = .FAILED;
        return null;
    }

    shader := ctx.resources.lighting.shader;
    for i: 0..model.materialCount - 1 {
        model.materials[i].shader = shader;
    }

    model_asset.model = model;
    model_asset.state = .LOADED;

    return *model_asset.model;
}

#scope_file

#run {
    catalog: Asset_Catalog;
    init_assets(*catalog);
    test_register_models(*catalog);
}

test_register_models :: (catalog: *Asset_Catalog) {
    a := register_model(catalog, "trees/birch.glb");
    b := register_model(catalog, "trees/spruce.glb");
    c := register_model(catalog, "trees/birch.glb");

    print("a=%, c=%\n", a, c);

    assert(a == c);
    assert(a != b);
    assert(catalog.models.count == 3);
}
