<?php
namespace App\Http\Controllers\Owner;
use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use App\Models\Futsal;

class FutsalController extends Controller {
    public function me(Request $req) {
        $f = Futsal::where('owner_id',$req->user()->id)->firstOrFail();
        return response()->json($f);
    }
}
