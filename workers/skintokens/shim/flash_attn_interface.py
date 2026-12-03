"""Stand-in for flash-attn's `flash_attn_interface` (not built on Windows), on PyTorch's scaled_dot_product_attention.
workers/skintokens/run.py puts this folder on PYTHONPATH, so SkinTokens and its Blender helper process both find it."""
import torch.nn.functional as F


def flash_attn_func(q, k, v, *args, causal=False, softmax_scale=None, **kwargs):
    dtype = q.dtype  # flash-attn layout (batch, length, heads, dim); sdpa wants (batch, heads, length, dim)
    q, k, v = q.transpose(1, 2), k.to(dtype).transpose(1, 2), v.to(dtype).transpose(1, 2)
    if k.shape[1] != q.shape[1]:
        rep = q.shape[1] // k.shape[1]
        k, v = k.repeat_interleave(rep, dim=1), v.repeat_interleave(rep, dim=1)
    out = F.scaled_dot_product_attention(q, k, v, is_causal=causal, scale=softmax_scale)
    return out.transpose(1, 2).contiguous(), None
