# Read WSDL 1.1

```blood
namespace convert.wsdl
pub const MOST_FILES: u64 = 64
pub struct Included { place: str, text: str = "", why: str = "" }
pub fn is_wsdl(text: str) -> bool
pub fn references(text: str, place: str) -> Vec<str>
pub fn read(text: str, included: Vec<Included>, mut ids: model.Ids) -> convert.postman.Read fails { model.Problem }

namespace collection.exchange.wsdl
pub fn read(path: str, mut ids: model.Ids) -> collection.exchange.bruno.Import needs { model.contract.Files } fails { model.Problem }
pub fn read_within(folder: str, path: str, mut ids: model.Ids) -> collection.exchange.bruno.Import
    needs { model.contract.Files } fails { model.Problem }
```

`is_wsdl` looks at the first element. It says yes to WSDL 2.0 too, and `read` then gives a problem that says that only 1.1 can be read.
`read` opens no file. Ask `references` for the files that the WSDL names (its own `place` is `""`), read them, ask again for what those
name, and give all of them as `included`. A `place` is a path from the folder of the WSDL and can start with `../`.
Put the reason in `why` when a file could not be read. The same input and `model.Ids` give the same entries in the same order.

- A service is a folder. With one port its requests are directly in it, as in Bruno; with more, each port has a folder.
- An operation is a `POST` with an example envelope, `Content-Type` and `SOAPAction`. SOAP 1.2 has its action in `Content-Type`.
  The address stands in the request, as in Bruno. There is no environment.
- The example follows the schema: sequence, choice, all, any, groups, extension, restriction, attributes, first enumeration,
  `minOccurs`, `maxOccurs`, `form`, `elementFormDefault`, SOAP arrays, document and rpc, header parts. Comments in it say what is
  optional, repeated, a choice or recursive.
- Without support, but with a warning: the changes in `xsd:redefine` and `xsd:override`, policies, plain HTTP bindings.
  An abstract type or element gets a comment in the example, because `xsi:type` and substitution groups are not filled in.
- No warning repeats the sign-in of an address, nor its query unless that is only `?xsd=…`.
- Only the five entities of XML and characters by number are opened. A DOCTYPE is stepped over.
- The limits are 64 MiB of text, 96 levels, 1,000,000 elements and 4,000,000 attributes in all files together, 1,000 attributes
  and 500 prefixes for one element, 30,000 requests, 128 MB of output and 10,000 warnings. An example has at most about 128 KB. One that would be
  larger is written with fewer levels, with a warning.

The file reader reads `.xsd` and `.wsdl` files of up to 10 MiB in the folder of the WSDL, or in the `folder` that a person chose. It never
goes through a link, out of that folder or to the network, and each file that it leaves out gets a warning.
Pass the result to `collection.exchange.save`.

Run `tools/queue.sh alone tools/blood.sh test pkg/convert/wsdl --release --tag slow --show-output` for the large and hostile files.
In a debug build the time limits do not hold: `--skip-tag slow`.
