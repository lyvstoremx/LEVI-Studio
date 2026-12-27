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
        string src = Path.Combine(dir, "salida");
        if (File.Exists(src)) { File.Copy(src, Path.Combine(dir, "holo"), true); File.Delete(src); }
        AssetDatabase.Refresh();
    }
}
