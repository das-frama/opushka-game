run_prefab_tests :: () {
    run_test("prefab/catalog", test_prefab_catalog);
}

test_prefab_catalog :: () {
    prefab: Prefab_Catalog;
    assets: Asset_Catalog;
    register_model_prefabs(*prefab, *assets);
}
