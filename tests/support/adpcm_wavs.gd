## Small WAV files in Microsoft ADPCM, and the 16-bit PCM another decoder
## (the system's own converter) gives for them, in base64. Their blocks hold
## a tone and random nibbles, so that every predictor is used and samples
## clamp. Mono: 22050 Hz, four blocks of 64 bytes (116 frames each), its
## `fact` chunk 8 frames short of them; its PCM is all 464 frames. Stereo:
## 48000 Hz, blocks of 128 bytes (116 frames), the third cut to 91 bytes (79
## frames), so its data is odd, padded, a LIST chunk after it; `fact` says
## 311 frames; its PCM is those 311.
extends RefCounted

const MONO_FRAMES := 456
const MONO_BLOCKS_FRAMES := 464
const STEREO_FRAMES := 311

const MONO := (
	"UklGRlIBAABXQVZFZm10IDIAAAACAAEAIlYAAIUvAABAAAQA"
	+ "IAB0AAcAAAEAAAACAP8AAAAAwABAAPAAAADMATD/iAEY/2Zh"
	+ "Y3QEAAAAyAEAAGRhdGEAAQAAAMgA6AMAALdiIiAf/cvdzc3u"
	+ "7wElNEQzNCIgD9y9zN3d3eASRTU0MzMjEP3Lzb7d3d4AE1RE"
	+ "M0MyMR/tvMzdzQNAAAz+4Px3dzEhAO7czNzd3u/xNEU0NDIy"
	+ "IQ/b29zc3t7/AjVENDNCMhD+28zc3c7u8BM2NEMzQiIA/cvc"
	+ "zd0FuAswdUhxZm7S2/wRQtPe82Ie8dogEgLx20sU3uBE3gLy"
	+ "C8/Q7m4EDvHtS+7zIU3vEzbDxN//7eQQ2xD0Bf3vARAAAIAA"
	+ "g3oO6KBW+Z0TyjxizfHa0SzRMsI60zEUQdKwIkAx+t8P8c7SbiQOPuTy7M8qDQ/lIi8/IDGA4w/CvQ=="
)

const MONO_PCM := (
	"AADoAwAAuQinGpsmVzH7OqNDo0MgR/5DLkGcOYww+SL3FUgK"
	+ "TPy576ngHdMBy7nDL71AukC6nbzbwF7KfNNk3njrJPs6Cd8V"
	+ "OiHSLvg2Sj7cRNxE3ER7QhI8ZjTqKOkdvRD1AMTyBOaR2krQ"
	+ "EcfIvtK50rnSu2q/3sWJz8vYpObo88wDFRLqHm8qyDT6OlJD"
	+ "0UXRRc5DZD7oNzMuyyGjFvAFRvvo7AHgatQCyqvAE7sTuxO7"
	+ "Gb2MwrHKGdWR4YHw7/3+CW4YaiUTMQ04c0FDRMlGhURzQPc6"
	+ "wzJHKLcbpwwb//HyYeRK1+D8DP6B/1IDXwwWIk014Dd9RElH"
	+ "lkbCRhc+gzh6L0Al1hgACpX9X+0O4MnT2cgzwxS9ObuluAS8"
	+ "hcKwyXHSDeDK6/r6ewfeF1AlcyzPODA+cURKRtNFL0NtPAUz"
	+ "virpHCIR1wFE9cjkQdcQ0J/DNb67u+m4nbn6vhbFts6O2qzo"
	+ "fvTpA5QQPxwYKwcyoz4SRJFG8UX9QiQ+1DcoLjMi9BMFCHT4"
	+ "q+vj3+XQ5Mn8wUq7EbmfuZ+8VcT/yTjWzeB77qP+MwyeGLQj"
	+ "7jGPOAxAZEbORDNFH0LgOhczqSb/Gy0O3f0q8KDjbdhIcTB1"
	+ "/3//f/9/f8IAgFDjAIAAgACAAIAg6/9//3//fwCAZqgAgACA"
	+ "AICGIv9//3//f8viAIAAgACAAIA4TP9//3//f/99/39zSoxN"
	+ "HM4AgOk4AIAAgP9/ldAAgACAAIL/f/9/AIAAgACCWjI+c/9/"
	+ "/38AgACAAIAAgACCAIAAgP9/jlGLKv9//395ogCAlr4AgACA"
	+ "/3/HzACAAIAAgP9//3//f/9/KJUAgACASbr/f/9//38AgKbX"
	+ "AID/f5bSAIAAgACAAIAAgACA/HD/f/9/gNAAgJqTOKUAgIpU"
	+ "/3//f2MWAIAAgACAAIMAgACAAIAAgACAAIAAgACAAICvhT6W"
	+ "LaNVmQCAAIDOkOfOwNYAgNKKAIBqR/9/wLwAgACA8LwAgACA"
	+ "AIBg2P9/SgoAgACAHk//f/zRnalWNQCAAID/f/9//3//f/9/"
	+ "/3//f0mLAIAAgACAAj3/f/9//3//f/9/qj0AgACAAIAAgACA"
	+ "AIDDxQCAAIAAgFT5/3+qLP9//3//f2vCUgQ1rQCAy0n/f/9/"
	+ "dQgAgACAAIC+CgCAAIAAgACAAIAAgP9//3//f/9/dyv/f/9//3//f/9//38AgACAAID/f/9/8DEAgACAAIAAgA=="
)

const STEREO := (
	"UklGRroBAABXQVZFZm10IDIAAAACAAIAgLsAAOXOAACAAAQA"
	+ "IAB0AAcAAAEAAAACAP8AAAAAwABAAPAAAADMATD/iAEY/2Zh"
	+ "Y3QEAAAANwEAAGRhdGFbAQAAAgRkAIQDAABYGwAAcBcJcHFx"
	+ "cVFBMkEyMjMyIyMTBOPTs8TDw9PD09PT0+LyAREgT01LTE07"
	+ "PE08PCwtHQz87czNzczM3t3c3d3d7fwNLE5NXT5NTT49Pj4/"
	+ "PyER8uTFs8XTxMTT1NTT1OP0AxQzVENDNENDNDMzMyQjEwPz"
	+ "1LIGANAHKADgsWQA+K1aADrucNh53wPU+lTGbgL+u+9KEgg6"
	+ "AlDeDizgPxHQFOHA5bFBFALaD/DCUS4fzezyEj/XsO1D3u7P"
	+ "PSLu68/PSzHOLeM7Lg0+7b7dG+2yQDXjI+0DNO2/NOIAveI1"
	+ "1O0yHf4BLk2kLjTb8APk0AAls6DU4QQGkAGwBOAuINH4KgjV"
	+ "h90wQDIwIjIiFPL007PF07PT1cPT0+Tk4vMUIjNUQkI0QkIj"
	+ "MjIjIhIS8eLPwc7Py97b3szs3f36Dh0sTlw9TUw9PD48TS4c"
	+ "Hg3t3cwATElTVAQAAABJTkZP"
)

const STEREO_PCM := (
	"AABwFwAAWBsAAAYBbwL1ANMFdwjyDbwOcSHsE0k5Khg0SZUb"
	+ "1kG1ItxOgiTsRlsptz8tLTw5+jJpM/Q0yh6XOKgbSTtsDCs9"
	+ "AAAIQPTrCkL95E1DktfvQ1TMfEUMwlhGuLWcRjG9YUb8r7pF"
	+ "Cbi7RFm/ckPsxexB1Ms3QMLgpT348RY7AAD5N1ML/jRYFK4x"
	+ "jCQpLtArKSqINN0l/D5jIYhLaR3vQ8IYCD2dExxJKg/BQVsK"
	+ "EzsVBWIjO//KH0/6Rw429gAAfvF79AbsTuuK59TaNeJw0+fd"
	+ "kMqA2uy/ONYss+TQ6LoTz+3BuMs7yFDH5833wwDTh8GS1+C/"
	+ "yufnviD1BL0AANu7jBG5uYQfSbrIJXy5nzhDuUU26roAQYG7"
	+ "8E1xvBdGqb73PgzAkThvwtAy1sSlLeLHASnOyo4Yps4HCzLS"
	+ "GPbi1TTu/9kI4JTeF9DG4sTCvufvyEXsDL4Y8eywUvbhuMf6"
	+ "HMC2/5rGPgVwzN8JrdExD0LkkhOK87gYAADnHA4K9CEYG/4l"
	+ "kSj+Ktgz8C4sPvUx6Tf1NfhC+zhMUCk7NkhWPuBAnUBHOh5C"
	+ "WTT0QloftEQqHL1FpgwpRgAAEEbL9YdFf+TGRdTWKUT4rVoA"
	+ "4LFkACbqdP9PF9T+mWPU/g5W3Pz/f7H3VxTs9SarrvoAgF4A"
	+ "AIAm9gQaxgNWFEQc/3/wC/9/mhoCB24NAIDc7wCAaub/f4Kz"
	+ "/39y1f9PAID/fwCAf3voNv9/6DYAgEajAIAAgKZtAICEcQCA"
	+ "/38AgP9/q7mqlqu5AIDXcwCA/38AgP9/AID/fwCA/3//f/9/"
	+ "/3//f/9P/38AgACAAIAAgACAAIAAgApK/3//f/9/69z/f6qT"
	+ "AIAAgACAAIAAgM4N/wD/f/9/xUb3/v9/AID/fwCAAID/f/9/"
	+ "swgnzQCAAIAAgACA/38AgP9/hPQHstaLAIAAgACAAIAAgACA"
	+ "/38AgP9/4OAAgACA6LQAgACAwFL/fwCA/38AgP9PAID/fwCA"
	+ "6f4AgACAAIAAgACAVAAAgCrkAIAAgDIY/38yGP9//38AgP9/"
	+ "hpD/fwCAY5IGodtn/3//f/9/BJoAgACAPeGAd3Oc/39wg/9/"
	+ "AIBWzACA8Df/f/9/ADH/fwCAAIDe42Ym/38AgP9/AID/T1W8"
	+ "sWIAgP9/AIAAgPwuqI4Qxv9//38yOgCAFp0AgACAYHMAgP9/"
	+ "AID/fwCw/3/QTf9/SwL/fwCA/38AgP9/AID/f/gqCNXgLiDR"
	+ "ch/5/2oPtggVG10NgyiRDJIzbReOPHsYFUBnHetFpiJwRwQl"
	+ "nkVXLOQ+xy3TOHEyhy81NvYj3zW+FjA6dwsRQAD8u0Ie7k0/"
	+ "i+IqQS7V7kUxyr1ISMEzRtu9JkRlu5dIwrl+RHy71EAnwgJE"
	+ "TMraP2vTBT3W3l5B8OunPmn6vDSkBsg0dRRNMj0ktCwzLMUr"
	+ "NzcGJyNAVB+IQ78b9UUoF5FEdBL1QpUOXTzjCEU0SAZAKev+"
	+ "ZB0G+20QGPUSAuXx+PGw633kMehR2aXhJ9A830jFOtulwHrU"
	+ "abl7z3i6fs/Ouy3JEcCqx3vGZsVtzvK+VtmuwXPnH78v9JW7"
	+ "VAIWuz4S/riKHwK5hyoMtoEzWr28Oha9lENGudpGLb/KRQG+"
	+ "c0Q0wytAz8VIN57HQy1NypIizsg="
)


static func bytes(base64: String) -> PackedByteArray:
	return Marshalls.base64_to_raw(base64)
