run_test :: (name: string, test: ()) {
    print("RUN  %\n", name);

    test();

    print("PASS %\n", name);
}
