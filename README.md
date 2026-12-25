# Qwen4-35B-A3B on a Radeon Pro 5500M with the stock Boot Camp driver (21.30)

[Tiếng Việt](README.vi.md)

A 2019 16-inch MacBook Pro running Windows can write about 37 tokens/s with a 35B model, on Apple's own graphics driver. No modified driver needed.

**The engine is not mine.** All the hard work is [Keoian/shifter-windows-radeon-5500m](https://github.com/Keoian/shifter-windows-radeon-5500m) (Apache 2.0), which its author tested with AMD driver 23.9.3. This repo holds four small patches that make it give correct results on driver 21.30, plus notes on speed. The patches and this text were written with the help of Claude (Anthropic) and tested on one machine.

## Is this your problem?

- Radeon Pro 5500M (or another RDNA1 card) with driver 21.30.45.22, which only offers Vulkan 1.2
- The engine refuses to start, or starts and gives NaN or nonsense

## What was wrong

| Symptom | Cause on driver 21.30 | Fix |
|---|---|---|
| Will not start | The engine asks for Vulkan 1.3 | Use the matching 1.2 extensions, shaders built for 1.2 (patch 1) |
| NaN, garbage in matrix products | The driver ignores the requested subgroup size of 32 and runs 64 | Ask for "varying" subgroup size; the driver then runs 32 (patch 1) |
| Experts decode wrongly | `dotPacked4x8EXT(x, 0x01010101)` with a literal constant sums only the lowest byte | Hide the constant from the compiler (patch 2) |

The dot-product bug is the nasty one: no error, just wrong numbers. If you write Vulkan compute shaders for this driver, check for it.

Two optional patches:

- **Patch 3** reads a list of token ids to draft first. The built-in list is almost all English. With a list of about 10,000 common Vietnamese tokens, prose went from 1.51 to 2.09 tokens per round. `make-draft-list.py` makes a list from any large text in your language (a simple version, not the exact script behind my numbers).
- **Patch 4** writes the expert use counts to a file (`ENGINE_PROFILE_OUT=file`), in the form the engine reads as its expert profile.

## How to use it

The patches apply to commit `e8e5141` of the engine.

```sh
git clone https://github.com/Keoian/shifter-windows-radeon-5500m
cd shifter-windows-radeon-5500m
git checkout e8e5141
git apply /path/to/this-repo/patches/*.patch
sh /path/to/this-repo/build-shaders-vk12.sh
# optional, for a language other than English:
python /path/to/this-repo/make-draft-list.py tokenizer.json big-text.txt > build/mtp-list.txt
```

Then build the engine, download the model files (about 27 GB) and start the server as the engine's own README says.

- The shaders need a recent `glslc`. The one in Ubuntu's packages failed for me with `GL_EXT_integer_dot_product not supported`.
- `pip install "tokenizers<0.23"`: version 1.0 dropped a function the server calls.
- To test the Vulkan 1.2 path on a newer driver, set `ENGINE_FORCE_VK12=1`.

## Speed

MacBook Pro 16" 2019, i9-9980HK, 32 GB RAM, Radeon Pro 5500M 8 GB, Windows. Short prompts, Vietnamese text, tokens/s:

| | Prose | Step-by-step calculations |
|---|---|---|
| Machine cool | 37 | 52 |
| After about 3 minutes, max CPU state 99 % | 30 | 40 |
| After about 3 minutes, max CPU state 100 % | 18 | 26 |
| 15 minutes without a break, 99 % | 20 | 26 |

Loading takes 100 to 150 seconds. Reading one picture takes about 8 seconds.

### Heat is the limit, and 99 % helps

CPU and GPU share one cooler. Setting the maximum processor state to 99 % made the hot machine much faster at writing:

```bat
powercfg /setacvalueindex scheme_current sub_processor PROCTHROTTLEMAX 99
powercfg /setactive scheme_current
```

It has a price: other programs got slower, to 55 % on one core and 80 % on all cores. Set it back to 100 when the model is idle. 98 % gave no more than 99 %.

## Is the model any good at this size?

On my own 119 hard geophysics questions in Vietnamese, working alone, it got 100 right. `qwen3:8b` on the same machine got 72. It still makes confident mistakes, so check numbers with code.

## Limits

- One machine, one driver version. Reports from others are welcome.
- Patch 1 also ends every command buffer with a full barrier. I added it while looking for the bug and did not check whether it is needed.
- Do not create GPU buffers over 2 GB: the engine's author found that this hangs the card. Patch 1 keeps the limit.

## License

Apache 2.0, like the engine. See [LICENSE](LICENSE).
