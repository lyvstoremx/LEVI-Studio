Shader "FF/HoloLEVI"
{
    Properties
    {
        _BaseColor ("Base", Color) = (0.015,0.015,0.02,1)
        _RimColor ("Rim", Color) = (1,1,1,1)
        _RimPower ("Rim Power", Range(1,10)) = 4.5
        _RimIntensity ("Rim Intensity", Range(0,10)) = 4
        _GlowColor ("Glow", Color) = (1,0.12,0.6,1)
        _GlowIntensity ("Glow Intensity", Range(0,10)) = 3
        _CrackColor ("Crack", Color) = (1,0.15,0.65,1)
        _CrackScale ("Crack Scale", Range(1,60)) = 14
        _CrackWidth ("Crack Width", Range(0.005,0.5)) = 0.05
        _SpecPower ("Spec Power", Range(20,400)) = 180
        _SpecIntensity ("Spec Intensity", Range(0,4)) = 1.3
        _ScanSpeed ("Scan Speed", Range(0,10)) = 2
        _ScanScale ("Scan Scale", Range(10,400)) = 130
        _ScanIntensity ("Scan Intensity", Range(0,3)) = 0.5
        _Outline ("Outline", Range(0,0.1)) = 0.02
    }
    SubShader
    {
        Tags { "Queue"="Geometry" "RenderType"="Opaque" }
        LOD 300
        CGINCLUDE
        #include "UnityCG.cginc"
        struct appdata { float4 vertex:POSITION; float3 normal:NORMAL; float2 uv:TEXCOORD0; };
        struct v2f { float4 pos:SV_POSITION; float3 wN:TEXCOORD0; float3 wP:TEXCOORD1; float2 uv:TEXCOORD2; };
        float4 _BaseColor, _RimColor, _GlowColor, _CrackColor;
        float _RimPower, _RimIntensity, _GlowIntensity, _CrackScale, _CrackWidth;
        float _SpecPower, _SpecIntensity, _ScanSpeed, _ScanScale, _ScanIntensity, _Outline;
        v2f vert (appdata v)
        {
            v2f o;
            o.pos = UnityObjectToClipPos(v.vertex);
            o.wP = mul(unity_ObjectToWorld, v.vertex).xyz;
            o.wN = UnityObjectToWorldNormal(v.normal);
            o.uv = v.uv;
            return o;
        }
        float seam (float2 uv)
        {
            float2 g = uv * _CrackScale;
            float2 f = abs(frac(g) - 0.5);
            return 1 - smoothstep(0, _CrackWidth, min(f.x, f.y));
        }
        float fres (float3 N, float3 V, float p)
        {
            return pow(1 - saturate(dot(normalize(N), normalize(V))), p);
        }
        float scan (float3 wp)
        {
            float s = sin(wp.y * _ScanScale - _Time.y * _ScanSpeed) * 0.5 + 0.5;
            return step(0.93, s) * _ScanIntensity;
        }
        float4 fragBody (v2f i) : SV_Target
        {
            float3 N = i.wN;
            float3 V = _WorldSpaceCameraPos - i.wP;
            float3 L = normalize(float3(0.35, 0.75, 0.55));
            float3 H = normalize(L + normalize(V));
            float spec = pow(saturate(dot(N, H)), _SpecPower) * _SpecIntensity;
            float rim = fres(N, V, _RimPower) * _RimIntensity;
            float cr = seam(i.uv);
            float3 col = _BaseColor.rgb;
            col += spec;
            col += rim * _RimColor.rgb;
            col += cr * _CrackColor.rgb * _GlowIntensity;
            col += scan(i.wP) * _CrackColor.rgb;
            return float4(col, 1);
        }
        float4 fragRim (v2f i) : SV_Target
        {
            float3 V = _WorldSpaceCameraPos - i.wP;
            float rim = fres(i.wN, V, _RimPower);
            return float4(_RimColor.rgb * rim * _RimIntensity, 1);
        }
        float4 fragGlow (v2f i) : SV_Target
        {
            float3 V = _WorldSpaceCameraPos - i.wP;
            float rim = fres(i.wN, V, _RimPower * 0.6);
            return float4(_GlowColor.rgb * rim * _GlowIntensity, 1);
        }
        ENDCG
        Pass
        {
            Tags { "LightMode"="ForwardBase" }
            Blend One Zero
            ZWrite On
            Cull Back
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment fragBody
            #pragma target 3.0
            ENDCG
        }
        Pass
        {
            Blend One One
            ZWrite Off
            Cull Back
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment fragRim
            #pragma target 3.0
            ENDCG
        }
        Pass
        {
            Blend One One
            ZWrite Off
            Cull Front
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment fragGlow
            #pragma target 3.0
            ENDCG
        }
    }
    SubShader
    {
        Tags { "Queue"="Geometry" "RenderType"="Opaque" }
        CGINCLUDE
        #include "UnityCG.cginc"
        struct appdata { float4 vertex:POSITION; float3 normal:NORMAL; float2 uv:TEXCOORD0; };
        struct v2f { float4 pos:SV_POSITION; float3 wN:TEXCOORD0; float3 wP:TEXCOORD1; float2 uv:TEXCOORD2; };
        float4 _BaseColor, _RimColor, _CrackColor;
        float _RimPower, _RimIntensity, _CrackScale, _CrackWidth, _GlowIntensity;
        v2f vert (appdata v)
        {
            v2f o;
            o.pos = UnityObjectToClipPos(v.vertex);
            o.wP = mul(unity_ObjectToWorld, v.vertex).xyz;
            o.wN = UnityObjectToWorldNormal(v.normal);
            o.uv = v.uv;
            return o;
        }
        float4 fragBody (v2f i) : SV_Target
        {
            float3 V = _WorldSpaceCameraPos - i.wP;
            float rim = pow(1 - saturate(dot(normalize(i.wN), normalize(V))), _RimPower);
            float3 col = _BaseColor.rgb + rim * _RimColor.rgb * _RimIntensity;
            return float4(col, 1);
        }
        ENDCG
        Pass
        {
            Tags { "LightMode"="ForwardBase" }
            Blend One Zero
            ZWrite On
            Cull Back
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment fragBody
            #pragma target 3.0
            ENDCG
        }
        Pass
        {
            Blend One One
            ZWrite Off
            Cull Back
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment fragBody
            #pragma target 3.0
            ENDCG
        }
    }
    SubShader
    {
        Tags { "Queue"="Geometry" "RenderType"="Opaque" }
        Pass
        {
            Tags { "LightMode"="ForwardBase" }
            Blend One Zero
            ZWrite On
            Cull Back
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #include "UnityCG.cginc"
            struct appdata { float4 vertex:POSITION; float3 normal:NORMAL; };
            struct v2f { float4 pos:SV_POSITION; float3 wN:TEXCOORD0; float3 wP:TEXCOORD1; };
            float4 _BaseColor;
            v2f vert (appdata v)
            {
                v2f o;
                o.pos = UnityObjectToClipPos(v.vertex);
                o.wP = mul(unity_ObjectToWorld, v.vertex).xyz;
                o.wN = UnityObjectToWorldNormal(v.normal);
                return o;
            }
            float4 frag (v2f i) : SV_Target
            {
                return float4(_BaseColor.rgb + i.wN * 0.1, 1);
            }
            ENDCG
        }
    }
    SubShader
    {
        Tags { "Queue"="Geometry" "RenderType"="Opaque" }
        Pass
        {
            Tags { "LightMode"="ForwardBase" }
            Blend One Zero
            ZWrite On
            Cull Back
            ColorMask 0
        }
    }
}
