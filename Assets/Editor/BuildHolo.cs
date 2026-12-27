using UnityEditor;
using System.IO;

public class BuildHolo
{
    [MenuItem("Holo/Build")]
    public static void Build() { Run(); }

    public static void CI() { Run(); }

    static void Run()
    {
        string shader = "Assets/holoArcos.shader";
        var imp = AssetImporter.GetAtPath(shader);
        if (imp != null) { imp.assetBundleName = "holo"; imp.SaveAndReimport(); }

        string dir = "salida";
        Directory.CreateDirectory(dir);
        BuildPipeline.BuildAssetBundles(dir, BuildAssetBundleOptions.ChunkBasedCompression, BuildTarget.iOS);

        string manif = Path.Combine(dir, "salida");
        if (File.Exists(manif)) File.Delete(manif);
        if (File.Exists(manif + ".manifest")) File.Delete(manif + ".manifest");

        string bundle = Path.Combine(dir, "holo");
        if (!File.Exists(bundle) || new FileInfo(bundle).Length < 3000)
            throw new System.Exception("Bundle vacio: el shader no se incluyo");

        AssetDatabase.Refresh();
    }
}
