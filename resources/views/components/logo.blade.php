@props(['dark' => false])
<span {{ $attributes->merge(['class' => 'inline-flex items-center gap-2.5']) }}>
    <img src="{{ asset('images/softrenix-logo.png') }}" alt="{{ config('app.name') }}" class="w-8 h-8 rounded-lg object-contain shrink-0 shadow-sm">
    <span class="font-extrabold tracking-tight text-[17px] {{ $dark ? 'text-white' : 'text-zinc-900' }}">{{ config('app.name') }}</span>
</span>
