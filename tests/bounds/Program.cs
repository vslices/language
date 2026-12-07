using System.Globalization;
using System.Numerics;

if (args.Length != 1)
    throw new ArgumentException("Provide the Lean membership oracle TSV.");
var count = 0;
var admitted = 0;
var rejected = 0;
var seen = new HashSet<string>();
foreach (var line in File.ReadLines(args[0]))
{
    var fields = line.Split('\t');
    if (fields.Length != 4)
        throw new InvalidDataException("Invalid membership row.");
    var name = fields[0];
    var input = BigInteger.Parse(fields[1], CultureInfo.InvariantCulture);
    var shouldAccept = bool.Parse(fields[2]);
    seen.Add(name);
    try
    {
        var actual = BoundedGenerated.Create(name, input);
        if (!shouldAccept)
            throw new Exception($"{name} unexpectedly accepted {input}.");
        if (actual.Representation != fields[3] || actual.Value != input)
            throw new Exception($"{name} representation/value mismatch: {actual}.");
        admitted++;
    }
    catch (ArgumentOutOfRangeException)
    {
        if (shouldAccept)
            throw new Exception($"{name} unexpectedly rejected {input}.");
        rejected++;
    }
    count++;
}
if (count != 3487 || seen.Count != 11)
    throw new Exception($"Unexpected membership coverage: {count} cases, {seen.Count} types.");
foreach (var name in seen)
{
    try
    {
        BoundedGenerated.Create(name, -BigInteger.One);
        throw new Exception($"{name} accepted a negative integer.");
    }
    catch (ArgumentOutOfRangeException) { }
}
Console.WriteLine($"PASS: {count} membership/representation cases ({admitted} admitted, {rejected} rejected); {seen.Count} negative boundary checks.");
