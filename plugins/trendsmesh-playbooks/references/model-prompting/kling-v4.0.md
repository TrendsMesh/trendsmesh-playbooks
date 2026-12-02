# Kling 4.0: prompting recipe (checked 2026-12-02)

Kuaishou's video model, on Replicate as `kwaivgi/kling-v4.0`. The model registry (`data/models/registry.yaml`)
offers it in the best group for image to video, at 720p (issue #186). Written for the plugin from the sources below;
each finding keeps the date it was made.

Sources:
- The Replicate model page, https://replicate.com/kwaivgi/kling-v4.0 (read 2026-12-02): its README ("What you can do
  with it", "How references are numbered", "Limits", "Tips for writing prompts") and the input schema the page
  embeds.
- Its price, Replicate's `billingConfig` on the same page, read 2026-12-02.
- The owner's blind test of 2026-12-02 (issue #186): one 15 s image-to-video scene (a person with a product, pouring,
  one spoken line), the same start frame and prompt, Kling 4.0 at 720p against MiniMax H3 at 768P. Kling 4.0 was
  preferred by a small margin on that one scene. It accepted a photoreal (AI-generated) face as the start image, and
  it made the sound and the spoken line word for word with no audio input.

## When the plugin uses it
- **Where the model registry offers it** (image to video, the best group, its 720p variant): the user picks it on the
  Models page. MiniMax H3 stays the selected one (`minimax-h3.md`).
- **A spoken line in the take:** it makes the sound and the voice itself. Its schema takes no audio, so a library
  voice, a voice sample or a recording cannot drive it; a brand voice or the user's own voice is a MiniMax H3 job, or
  the Voice Changer over the take (`tm tool elevenlabs sts`).

## Rules
- **Always send `resolution: "720p"`**: Replicate's default is 1080p, $0.235 a second instead of $0.157.
- **No video input.** `base_video` and `reference_videos` move the take to the video-input tier, billed on the input's
  length as well as the output's; the registry's price is the tier without one. Image inputs only.
- **The start frame:** `start_image` (the picked image). `end_image` and `middle_images` are keyframes; the take's
  shape then comes from the images, and `aspect_ratio` is ignored, so the start frame is made at 9:16 for a vertical
  take.
- **References:** `reference_images` for a character, a product or a place, up to 10 images across every image
  input. They can go with a start frame (no limit like MiniMax H3's). The prompt names each image as `@image_N`,
  numbered `start_image`, then `middle_images`, then `end_image`, then `reference_images`: with a start frame and two
  references, the references are `@image_2` and `@image_3`.
- **The prompt:** the subject, the action, the setting and the camera, in that order; for a longer take, what happens
  over time, one beat after another. A spoken line goes in quotes, with who says it and how.
- **`duration`:** 3 to 30 seconds (default 5): always send the take's length.

## Prices (Replicate `billingConfig`, 2026-12-02)
Per second of output video: with text, keyframe or reference image inputs (`model variant=no-video-input`) 720p
**$0.157**, 1080p $0.235; with a video input (`model variant=video-input`) 720p $0.094, 1080p $0.141, billed on the
output's length plus the longer of the input videos and the output. A cost line names its tier's criteria as the
price file holds them, `model variant=no-video-input, target resolution=720p`: 15 s is $2.36. Read the price again
with `tm tool replicate_price` before a pack: a price older than `pricing.max_age_days` is refused.
