run_assets_tests :: () {
    run_test("assets/register_models", test_register_models);
}

test_register_models :: () {
    catalog: Asset_Catalog;
    init_assets(*catalog);
    defer destroy_assets(*catalog);
    
    a := register_model(*catalog, "trees/birch.glb");
    b := register_model(*catalog, "trees/spruce.glb");
    c := register_model(*catalog, "trees/birch.glb");

    assert(a == c);
    assert(a != b);
    assert(catalog.models.count == 3);
}