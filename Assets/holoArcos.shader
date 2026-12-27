Shader "FF/HoloLEVI"
{
    Properties
    {
        _MainTex ("Albedo", 2D) = "white" {}
        _Mask ("Mask", 2D) = "black" {}
        _HoloColor ("Holo", Color) = (0.85,0.02,0.02,1)
        _RimColor ("Rim", Color) = (1,1,1,1)
        _BodyDark ("Body Dark", Range(0,1)) = 0.08
        _ScanDensity ("Scan Density", Float) = 180
        _ScanSpeed ("Scan Speed", Float) = 6
        _ScanStrength ("Scan Strength", Range(0,1)) = 0.65
        _GlitchAmount ("Glitch", Range(0,1)) = 0.35
        _GlitchSpeed ("Glitch Speed", Float) = 12
        _Flicker ("Flicker", Range(0,1)) = 0.15
        _Alpha ("Alpha", Range(0,1)) = 0.92
        _EmissiveR ("Emissive", Float) = 1
        _NameRepeat ("Name Repeat", Float) = 3
        _NameScroll ("Name Scroll", Float) = 0.15
        _NameSize ("Name Size", Range(0.05,1)) = 0.3
        _NameCenter ("Name Center", Range(0,1)) = 0.5
        _NameIntensity ("Name Intensity", Range(0,4)) = 2
    }
    SubShader
    {
        Tags { "Queue"="Transparent+1" "RenderType"="Transparent" }
        Blend SrcAlpha OneMinusSrcAlpha
        ZWrite Off
        Cull Back
        LOD 300
        CGINCLUDE
        #include "UnityCG.cginc"
        sampler2D _MainTex; float4 _MainTex_ST;
        sampler2D _Mask;
        fixed4 _HoloColor, _RimColor;
        half _BodyDark, _ScanDensity, _ScanSpeed, _ScanStrength;
        half _GlitchAmount, _GlitchSpeed, _Flicker, _Alpha, _EmissiveR;
        half _NameRepeat, _NameScroll, _NameSize, _NameCenter, _NameIntensity;
        static const float4 LEVI[5] = {
            float4(127,127, 15, 65),
            float4( 64, 73, 63, 64),
            float4( 64, 73, 64,127),
            float4( 64, 73, 63, 64),
            float4( 64, 65, 15, 65)
        };
        struct v2f {
            float4 pos : SV_POSITION;
            float2 uv  : TEXCOORD0;
            float3 wn  : TEXCOORD1;
            float3 wp  : TEXCOORD2;
        };
        half NameMask (float2 uv)
        {
            float x = frac(uv.x * _NameRepeat);
            int ch  = clamp((int)floor(x * 4.0), 0, 3);
            int col = clamp((int)floor(frac(x * 4.0) * 5.0), 0, 4);
            int row = clamp((int)floor((1.0 - uv.y) * 7.0), 0, 6);
            float4 sel = float4(ch == 0, ch == 1, ch == 2, ch == 3);
            float bits = dot(LEVI[col], sel);
            return fmod(floor(bits / pow(2.0, (float)row)), 2.0);
        }
        v2f vert (appdata_base v)
        {
            v2f o;
            float t = _Time.y;
            float3 wp = mul(unity_ObjectToWorld, v.vertex).xyz;
            wp.y += sin(t * 3.0 + wp.x * 18.0) * 0.004;
            float band = floor(wp.y * 42.0);
            float rnd = frac(sin(band * 12.9898 + floor(t * _GlitchSpeed)) * 43758.5453);
            wp.x += (rnd - 0.5) * _GlitchAmount * 0.02 * step(0.55, rnd);
            o.pos = mul(UNITY_MATRIX_VP, float4(wp, 1));
            o.wp = wp;
            o.wn = UnityObjectToWorldNormal(v.normal);
            o.uv = TRANSFORM_TEX(v.texcoord, _MainTex);
            return o;
        }
        fixed4 fragBody (v2f i) : SV_Target
        {
            float t = _Time.y;
            float3 viewDir = normalize(_WorldSpaceCameraPos - i.wp);
            half fres = pow(1.0 - saturate(dot(normalize(i.wn), viewDir)), 3.0);
            half scan = lerp(1.0, sin(i.wp.y * _ScanDensity - t * _ScanSpeed) * 0.5 + 0.5, _ScanStrength);
            half mask = tex2D(_Mask, i.uv).r;
            float2 nuv;
            nuv.x = i.uv.x + t * _NameScroll;
            nuv.y = (i.uv.y - _NameCenter) / _NameSize + 0.5;
            half glyph = 0;
            if (nuv.y > 0.0 && nuv.y < 1.0) glyph = NameMask(nuv) * _NameIntensity;
            fixed4 tex = tex2D(_MainTex, i.uv);
            half3 col = tex.rgb * _BodyDark;
            col += _HoloColor.rgb * (0.35 + fres * 1.1) * scan * _EmissiveR * max(mask, 0.35);
            col += _RimColor.rgb * pow(fres, 3.0) * 1.4;
            col += half3(1,1,1) * glyph * (0.7 + scan * 0.3);
            col += step(0.985, frac(sin(t * 3.0) * 43758.5453)) * 0.6;
            half alpha = _Alpha * saturate(0.80 + fres * 0.4) + glyph * 0.15;
            alpha *= 1.0 - _Flicker * step(0.94, frac(sin(t * 8.0) * 43758.5453));
            return fixed4(col, saturate(alpha));
        }
        fixed4 fragRim (v2f i) : SV_Target
        {
            float3 viewDir = normalize(_WorldSpaceCameraPos - i.wp);
            half fres = pow(1.0 - saturate(dot(normalize(i.wn), viewDir)), 3.0);
            return fixed4(_RimColor.rgb * fres * 1.6, 1);
        }
        fixed4 fragGlow (v2f i) : SV_Target
        {
            float3 viewDir = normalize(_WorldSpaceCameraPos - i.wp);
            half fres = pow(1.0 - saturate(dot(normalize(i.wn), viewDir)), 2.0);
            return fixed4(_HoloColor.rgb * fres * _EmissiveR, 1);
        }
        ENDCG
        Pass
        {
            Tags { "LightMode"="ForwardBase" }
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment fragBody
            #pragma target 3.0
            ENDCG
        }
        Pass
        {
            Blend One One
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment fragRim
            #pragma target 3.0
            ENDCG
        }
        Pass
        {
            Blend One One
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
        Tags { "Queue"="Transparent+1" "RenderType"="Transparent" }
        Blend SrcAlpha OneMinusSrcAlpha
        ZWrite Off
        Cull Back
        CGINCLUDE
        #include "UnityCG.cginc"
        sampler2D _MainTex; float4 _MainTex_ST;
        fixed4 _HoloColor;
        half _BodyDark, _Alpha;
        struct v2f { float4 pos : SV_POSITION; float2 uv : TEXCOORD0; float3 wn : TEXCOORD1; float3 wp : TEXCOORD2; };
        v2f vert (appdata_base v)
        {
            v2f o;
            o.pos = UnityObjectToClipPos(v.vertex);
            o.wp = mul(unity_ObjectToWorld, v.vertex).xyz;
            o.wn = UnityObjectToWorldNormal(v.normal);
            o.uv = TRANSFORM_TEX(v.texcoord, _MainTex);
            return o;
        }
        fixed4 frag (v2f i) : SV_Target
        {
            float3 viewDir = normalize(_WorldSpaceCameraPos - i.wp);
            half fres = pow(1.0 - saturate(dot(normalize(i.wn), viewDir)), 3.0);
            half3 col = tex2D(_MainTex, i.uv).rgb * _BodyDark + _HoloColor.rgb * fres;
            return fixed4(col, _Alpha);
        }
        ENDCG
        Pass
        {
            Tags { "LightMode"="ForwardBase" }
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            ENDCG
        }
        Pass
        {
            Blend One One
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            ENDCG
        }
    }
    SubShader
    {
        Tags { "Queue"="Transparent+1" "RenderType"="Transparent" }
        Pass
        {
            Tags { "LightMode"="ForwardBase" }
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off
            Cull Back
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #include "UnityCG.cginc"
            sampler2D _MainTex; float4 _MainTex_ST;
            fixed4 _HoloColor;
            struct v2f { float4 pos : SV_POSITION; float2 uv : TEXCOORD0; };
            v2f vert (appdata_base v)
            {
                v2f o;
                o.pos = UnityObjectToClipPos(v.vertex);
                o.uv = TRANSFORM_TEX(v.texcoord, _MainTex);
                return o;
            }
            fixed4 frag (v2f i) : SV_Target
            {
                return fixed4(tex2D(_MainTex, i.uv).rgb * 0.2 + _HoloColor.rgb * 0.3, 1);
            }
            ENDCG
        }
    }
    SubShader
    {
        Tags { "Queue"="Transparent+1" "RenderType"="Transparent" }
        Pass
        {
            Tags { "LightMode"="ForwardBase" }
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off
            Cull Back
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #include "UnityCG.cginc"
            sampler2D _MainTex; float4 _MainTex_ST;
            fixed4 _HoloColor;
            struct v2f { float4 pos : SV_POSITION; float2 uv : TEXCOORD0; };
            v2f vert (appdata_base v)
            {
                v2f o;
                o.pos = UnityObjectToClipPos(v.vertex);
                o.uv = TRANSFORM_TEX(v.texcoord, _MainTex);
                return o;
            }
            fixed4 frag (v2f i) : SV_Target
            {
                return fixed4(tex2D(_MainTex, i.uv).rgb * 0.2 + _HoloColor.rgb * 0.3, 1);
            }
            ENDCG
        }
    }
    Fallback "Mobile/Unlit"
}
