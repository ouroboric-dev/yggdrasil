# Using Yggdrasil

This section is for operators of the factory. It's organised by [Diátaxis](https://diataxis.fr/): `tutorials/`, `how-to/`,
`reference/`, `explanation/`, plus `operations/` for runbooks. It fills as v0 becomes usable:

- [How to create a realm](how-to/create-a-realm.md): a new realm flavor, from its name to its readiness assessment.
- [How to see a graph](how-to/see-a-graph.md): start `ygg graph`, read the overview and open a frame, read what a
  node's fields do, read a prompt, preview a realm, and read the verdict.
- [How to build a process from parts](how-to/build-a-process-from-parts.md): name the libraries in `factory.yaml`,
  run `voluspa/software`, set a parameter, read a library from its working folder, and move a pin with `ygg library pin`.
- [Change several repositories with one request](how-to/change-several-repositories.md): list the repositories of a
  company in one `umbrella.yaml`, approve the plan, and what to do each time the run waits for a merge.
- [Answer an approval point](how-to/answer-an-approval-point.md): answer a stop by hand, what `--seen` is, what to
  do when an answer is refused, and how a run waits for your answer.
- [Use beads as a tracker](how-to/use-beads-as-a-tracker.md): set `ygg backlog` up against a beads database, on the
  host or in a container, so that a sync keeps it current with its remote.
- [What the factory requires of a project](explanation/what-the-factory-requires-of-a-project.md): what the engine,
  a graph and a realm each ask of a project, and how to bring in a repository the factory did not create.
- [Operations](operations/README.md): name a graph, and run the content smoke run.
