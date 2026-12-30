# Read a collection of Bruno that is one file

```blood
namespace convert.bundle
pub struct Read {
    collection: model.Collection
    entries: Vec<convert.postman.Entry>
    environments: Vec<model.Environment>
    warnings: Vec<convert.postman.Warning>
}
pub fn is_bundle(text: str) -> bool
pub fn read(text: str, mut ids: model.Ids) -> Read fails { model.Problem }

pub struct ReadEnvironments { environments: Vec<model.Environment>, warnings: Vec<convert.postman.Warning> }
pub fn is_environments(text: str) -> bool
pub fn read_environments(text: str, mut ids: model.Ids) -> ReadEnvironments fails { model.Problem }

namespace collection.exchange.bundle
pub fn read(path: str, mut ids: model.Ids) -> collection.exchange.bruno.Import needs { model.contract.Files } fails { model.Problem }
```

There are two formats, and `read` tells them apart:

- OpenCollection, as YAML or JSON: `opencollection` at the top, with `items`. An `opencollection.yml` without items belongs to a
  folder, and `read` says so.
- The JSON that Bruno exports: `name`, `version` and a list of `items` at the top.

Both become the blocks that `convert.yml` and `convert.bru` also read from a folder, so a collection comes out the same from its
folder and from its file. A field that is new in Bruno belongs in those two, and in [json.blood](json.blood) under its name in the JSON.

- A folder comes before its children, and before the requests beside it. Then the numbers count. One without a number stands where
  it is in the file.
- A script file is in the entries as `.Script`, an app as `.App`. Scripts are JavaScript, letter for letter, and never run here.
- Passwords are `Unsaved`, on their way to the Keychain. No warning repeats a value.
- What cannot be read is left out with a warning, and the rest goes on.
- The limits are 64 MiB of text, 1,000,000 objects, 96 levels of nesting and 10,000 warnings. More is a `Problem`.

`read_environments` takes what the page of environments in Bruno exports: one environment, a list, or an object with a list.

The [test with two files of one collection](../../collection/exchange/bundle/twins_tests.blood) has most fields of both formats. To
time 30,000 requests: `tools/queue.sh alone tools/blood.sh test pkg/convert/bundle --release --tag slow --show-output`.
