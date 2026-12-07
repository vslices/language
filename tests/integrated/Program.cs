using System.Globalization;
using System.Numerics;

if (args.Length != 1)
    throw new ArgumentException("Provide the Lean oracle TSV.");

static BigInteger Parse(string value) => BigInteger.Parse(value, CultureInfo.InvariantCulture);
var count = 0;
var byFunction = new Dictionary<string, int>();
foreach (var line in File.ReadLines(args[0]))
{
    var fields = line.Split('\t');
    if (fields.Length < 3)
        throw new InvalidDataException("Invalid oracle row.");
    var input = fields[3..].Select(Parse).ToArray();
    var expected = (Representation: fields[1], Value: Parse(fields[2]));
    var actual = IntegratedGenerated.Invoke(fields[0], input);
    if (expected != actual)
        throw new Exception($"{fields[0]}({string.Join(", ", input)}): Lean={expected}, C#={actual}");
    byFunction[fields[0]] = byFunction.GetValueOrDefault(fields[0]) + 1;
    count++;
}
if (count != 12164 || byFunction.Count != 14)
    throw new Exception($"Unexpected oracle coverage: {count} cases / {byFunction.Count} definitions.");

(string Name, BigInteger[] Args)[] invalid =
[
    ("remaining", [-1]), ("remaining", [101]), ("nextMonth", [0]), ("nextMonth", [13]),
    ("nextIndex", [256]), ("nextIndex", [-1]), ("difference", [5, 101]), ("mixed", [0, -1]),
    ("monthAsPercent", [BigInteger.One << 80])
];
foreach (var (name, inputs) in invalid)
{
    try
    {
        IntegratedGenerated.Invoke("IntegratedFixture." + name, inputs);
        throw new Exception($"Invalid input accepted: {name}.");
    }
    catch (ArgumentOutOfRangeException) { }
}
Console.WriteLine($"PASS: {count} integrated behavior/representation comparisons, {byFunction.Count} functions, {invalid.Length} invalid input checks.");
