#load "../source/shared.jai";

#load "runner.jai";
#load "entity_storage_test.jai";
#load "assets_test.jai";
#load "prefab_test.jai";

main :: () {
    run_entity_storage_tests();
    run_assets_tests();

    print("\nAll tests passed!\n");
}
