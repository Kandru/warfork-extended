// Script-visible foundation types that AS_API/v2 leaves to the engine.
// Shared by the compile contract and runtime tests so both see one definition.

class Vec3
{
    float x;
    float y;
    float z;

    Vec3()
    {
        x = 0; y = 0; z = 0;
    }

    Vec3( float value )
    {
        x = value; y = value; z = value;
    }

    Vec3( float vx, float vy, float vz )
    {
        x = vx; y = vy; z = vz;
    }

    Vec3 opSub( const Vec3 &in other ) const
    {
        return Vec3( x - other.x, y - other.y, z - other.z );
    }

    float length() const
    {
        return x * x + y * y + z * z;
    }
}

class Cvar
{
    String cvarName;
    int integer;
    String string;

    Cvar( const String &in name, const String &in defaultValue, int flags )
    {
        cvarName = name;
        string = defaultValue;
        integer = defaultValue.toInt();
    }

    bool set( const String &in value )
    {
        string = value;
        integer = value.toInt();
        return true;
    }

    bool set( int value )
    {
        integer = value;
        string = "" + value;
        return true;
    }

    bool set( float value )
    {
        integer = int( value );
        string = "" + value;
        return true;
    }
}
