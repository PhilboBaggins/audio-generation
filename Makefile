

AUDIO_SECONDS := 3
AUDIO_RATE := 8000

WAVE_FILES := \
	sine-0400.wav sine-0800.wav sine-1200.wav \
	saw-0400.wav saw-0800.wav saw-1200.wav
SPECTROGRAM_FILES := $(WAVE_FILES:.wav=-spectrogram.png)
WAVEFORM_FILES := $(WAVE_FILES:.wav=-waveform.png)
MP3_FILES := $(WAVE_FILES:.wav=.mp3)
OGG_FILES := $(WAVE_FILES:.wav=.ogg)
MD_FILES := $(WAVE_FILES:.wav=.md)
PDF_FILES := $(MD_FILES:.md=.pdf)

FFMPEG := ffmpeg -hide_banner -loglevel warning -stats

ALL := $(WAVE_FILES) $(SPECTROGRAM_FILES) $(WAVEFORM_FILES) $(MP3_FILES) $(OGG_FILES) $(MD_FILES) $(PDF_FILES)

.PHONY: all clean

all: $(ALL)

%.wav:
	sox -n -r $(AUDIO_RATE) $@ synth $(AUDIO_SECONDS) $(shell echo $(*F) | cut -d'-' -f1) $(shell echo $(*F) | cut -d'-' -f2)

%-spectrogram.png: %.wav
	sox $< -n spectrogram -o $@

%-waveform.png: %.wav
	$(FFMPEG) -i $< -lavfi showwavespic=s=1920x1080:colors=0A70CC $@

%.mp3: %.wav
	$(FFMPEG) -i $< $@

%.ogg: %.wav
	$(FFMPEG) -i $< $@

%.md: %.wav %-spectrogram.png %-waveform.png %.mp3 %.ogg
	echo "# $*" > $@
	echo "" >> $@
	echo "## Details" >> $@
	echo "" >> $@
	echo "* Wave shape: $$(echo $(*F) | cut -d'-' -f1)" >> $@
	echo "* Frequency: $$(echo $(*F) | cut -d'-' -f2) Hz" >> $@
	echo "* Duration: ${AUDIO_SECONDS} seconds" >> $@
	echo "* Data rate: ${AUDIO_RATE}" >> $@
	echo "" >> $@
	echo "## Files" >> $@
	echo "" >> $@
	echo "* [WAV]($*.wav) - $$(stat -c%s $*.wav | numfmt --to=iec)" >> $@
	echo "* [MP3]($*.mp3) - $$(stat -c%s $*.mp3 | numfmt --to=iec)" >> $@
	echo "* [OGG]($*.ogg) - $$(stat -c%s $*.ogg | numfmt --to=iec)" >> $@
	echo "" >> $@
	echo "## Graphs" >> $@
	echo "" >> $@
	echo "![Spectrogram]($*-spectrogram.png)" >> $@
	echo "" >> $@
	echo "![Waveform]($*-waveform.png)" >> $@

# %.pdf: %.md
# 	#pandoc -V geometry:margin=10mm $< -o $@
# 	pandoc $< -o $@

%.typ: %.wav %-spectrogram.png %-waveform.png %.mp3 %.ogg
	echo "#import \"template.typ\" : *" > $@
	echo "#audio-sample-info(" >> $@
	echo "    name: \"$*\"," >> $@
	echo "    wave-shape: \"$$(echo $(*F) | cut -d'-' -f1)\"," >> $@
	echo "    frequency: $$(echo $(*F) | cut -d'-' -f2)," >> $@
	echo "    duration: \"${AUDIO_SECONDS} seconds\"," >> $@
	echo "    audio-rate: ${AUDIO_RATE}," >> $@
	echo "    wav-size: \"$$(stat -c%s $*.wav | numfmt --to=iec)\"," >> $@
	echo "    mp3-size: \"$$(stat -c%s $*.mp3 | numfmt --to=iec)\"," >> $@
	echo "    ogg-size: \"$$(stat -c%s $*.ogg | numfmt --to=iec)\"," >> $@
	echo ")" >> $@

%.pdf: %.typ template.typ
	typst compile $< $@

clean:
	rm -f $(ALL)
