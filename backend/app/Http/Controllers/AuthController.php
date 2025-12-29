<?php
namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rule;
use App\Models\User;

class AuthController extends Controller
{
    public function register(Request $request)
    {
 
    // Base rules for all roles
    $rules = [
        'name'     => 'required|string|max:255',
        'email'    => 'required|email|unique:users',
        'password' => 'required|min:6',
        'phone'    => 'required|digits:10|numeric', // Ensure phone is exactly 10 digits
        'role'     => ['required', Rule::in(['user', 'owner', 'organizer'])],
    ];

    // Add conditional rules based on role
    if ($request->role === 'user') {
        $rules['age'] = 'required|integer';
    } elseif ($request->role === 'owner') {
        $rules['extra'] = 'required|string';       // futsal_name
        $rules['location'] = 'required|string';
        $rules['lat'] = 'required|numeric';
        $rules['lng'] = 'required|numeric';
    } elseif ($request->role === 'organizer') {
        $rules['extra'] = 'required|string';       // organization
    }

    $validatedData = $request->validate($rules);

    // Prepare data for user creation
    $data = [
        'name'     => $validatedData['name'],
        'email'    => $validatedData['email'],
        'password' => Hash::make($validatedData['password']),
        'phone'    => $validatedData['phone'],
        'role'     => $validatedData['role'],
    ];

    if ($validatedData['role'] === 'user') {
        $data['age'] = $validatedData['age'];
    } elseif ($validatedData['role'] === 'owner') {
        $data['futsal_name'] = $validatedData['extra'];   // 'extra' holds futsal_name
        $data['location']    = $validatedData['location'];
        $data['lat']         = $validatedData['lat'];
        $data['lng']         = $validatedData['lng'];
    } elseif ($validatedData['role'] === 'organizer') {
        $data['organization'] = $validatedData['extra'];  // 'extra' holds organization
    }

    $user = User::create($data);
    // Send email verification notification
    if (method_exists($user, 'sendEmailVerificationNotification')) {
        $user->sendEmailVerificationNotification();
    }
    return response()->json(['message' => 'User registered successfully. Please check your email for verification link.'], 201);
}

    public function login(Request $request)
    {
        $request->validate([
            'email'    => 'required|email',
            'password' => 'required',
        ]);

        $user = User::where('email', $request->email)->first();

        if (!$user || !Hash::check($request->password, $user->password)) {
            return response()->json(['error' => 'Invalid credentials'], 401);
        }

        if (!$user->hasVerifiedEmail()) {
            return response()->json(['error' => 'Email not verified. Please check your inbox.'], 403);
        }

        $token = $user->createToken('auth_token')->plainTextToken;

        return response()->json([
            'token' => $token,
            'user'  => $user,
        ]);
    }
    public function logout(Request $request)
{
    $user = $request->user();
    // Revoke all tokens for this user (safe and robust)
    $user->tokens()->delete();
    return response()->json(['message' => 'Logged out successfully'], 200);
}

}
