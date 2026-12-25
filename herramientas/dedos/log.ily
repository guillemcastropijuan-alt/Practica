#(define (logp . xs) (let ((p (open-file (string-append (ly:parser-output-name) ".ev") "a"))) (display (string-join (map (lambda (x) (format #f "~a" x)) xs) "\t") p) (newline p) (close-port p)))
#(define (mom ctx) (let ((m (ly:context-current-moment ctx))) (format #f "~a:~a" (ly:moment-main m) (ly:moment-grace m))))
#(define (stf ctx) (let ((s (ly:context-find ctx 'Staff))) (if s (format #f "~a#~a" (ly:context-id s) (object-address s)) "-")))
#(define (org ev) (let ((o (ly:event-property ev 'origin))) (if (ly:input-location? o) (let ((l (ly:input-file-line-char-column o))) (format #f "~a:~a:~a" (basename (car l)) (cadr l) (caddr l))) "-")))
#(define (oid) (object-address (current-module)))
#(define (nlog ctx) (make-engraver (listeners
  ((note-event e ev) (logp "N" (mom ctx) (ly:pitch-semitones (ly:event-property ev 'pitch)) (ly:moment-main (ly:event-property ev 'length)) (stf ctx) (org ev)
     (string-join (map (lambda (a) (format #f "~a" (ly:event-property a 'digit))) (filter (lambda (a) (memq 'fingering-event (ly:event-property a 'class))) (ly:event-property ev 'articulations))) ",")))
  ((fingering-event e ev) (logp "F" (mom ctx) (ly:event-property ev 'digit) (stf ctx) (org ev)))
  ((sustain-event e ev) (logp "P" (mom ctx) (ly:event-property ev 'span-direction) (stf ctx)))
  ((tempo-change-event e ev) (logp "T" (mom ctx) (ly:event-property ev 'text) (ly:event-property ev 'metronome-count) (ly:event-property ev 'tempo-unit))))))
#(define (blog ctx) (make-engraver ((initialize e) (logp "S" (object-address ctx))) ((stop-translation-timestep e) (if (ly:context-property ctx 'measurePosition #f) (if (equal? (ly:context-property ctx 'measurePosition) (ly:make-moment 0)) (logp "B" (mom ctx) (ly:context-property ctx 'currentBarNumber)))))))
\layout { \context { \Voice \consists #nlog } \context { \Dynamics \consists #nlog } \context { \Score \consists #blog } }
#(define (set-octavation n) (make-music 'OttavaEvent 'ottava-number n))
#(define (override-auto-beam-setting . x) (make-music 'SequentialMusic 'void #t))
#(define (revert-auto-beam-setting . x) (make-music 'SequentialMusic 'void #t))
#(define (vlog ctx) (make-engraver (listeners ((volta-span-event e ev) (logp "V" (mom ctx) (ly:event-property ev 'span-direction) (ly:event-property ev 'volta-numbers))) ((volta-repeat-start-event e ev) (logp "RS" (mom ctx))) ((volta-repeat-end-event e ev) (logp "RE" (mom ctx) (ly:event-property ev 'alternative-number))))))
\layout { \context { \Voice \consists #vlog } \context { \Staff \consists #vlog } \context { \Score \consists #vlog } }
