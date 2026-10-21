;;; grid-select.el --- An alterative UI to select lists   -*- lexical-binding:t -*-

;; Author: Erica Lina Qi (Zenie) <EricaLinaQi@posteo.com>
;; Copyright (C) 2025 Erica Lina Qi <EricaLinaQi@posteo.com>
;;
;; Package-Requires: ((emacs "29.1") (f "0.21.0"))
;; Keywords: completion convenience
;; URL: https://codeberg.org/ZeniesQis/grid-select.git
;; Version: 0.8
;; SPDX-License-Identifier: GPL-3.0-or-later
;; Separator: -

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; An alternative interface to selection lists. Provides a grid where
;; the focus originates in the center. The grid is populated from the
;; center outward in a spiral and can be navigated with arrows and
;; filtered by typing letters.
;;
;; Enter chooses the current value and Escape or C-g quits.
;;
;; Given a list of items, create a table starting in the center
;; and moving outward. Each ring around the the center takes multiple
;; passes, such that the represented grid often resembles a diamond.
;; This will resolve to a grid at each odd square. 3x3, 5x5, 7x7 if
;; the number of items fits perfectly.
;;
;; Create a ring in a grid from the list, starting from the center
;; of the grid as (0,0).
;;
;; Basic rule: (x,y) -> (y,-x)
;;
;; Series                      Terminate.
;; (0,0)                          #(0,0) increment X

;; (1,0) (0,-1) (-1,0) (0, 1)     #(1,0) increment Y
;; (1,1) (1,-1) (-1, -1) (-1, 1)  #(1,1) increment X

;; (2,0) (0,-2) (-2, 0) (0, 2)    #(2,0) increment Y
;; (2,1) (1,-2) (-2, -1) (-1, 2)  #(2,1) invert
;; (1,2) (2,-1) (-1, -2) (-2, 1)  #(1,2) increment Y

;; (2,2) (2,-2) (-2, -2) (-2, 2)  #(2,2) increment X Y=0

;; (3,0) (0,-3) (-3, 0) (0, 3)    #(3,0) increment Y
;; (3,1) (1,-3) (-3, -1) (-1, 3)  #(3,1) Invert
;; (1,3) (3,-1) (-1, -3) (-3, 1)  #(1,3) increment Y

;; (3,2) (2,-3) (-3, -2) (-2, 3)  #(3,2) invert
;; (2,3) (3,-2) (-2, -3) (-3, 2)  #(2,3) increment X

;; (3,3) (3,-3) (-3, -3) (-3, 3)  #(3,3)

;; Basic functionality.
;;
;; A list of items and their coordinates in a grid is created following
;; the sequences above. That list is then used to destructively fill an
;; empty matrix created to the proper size. The size of the matrix is
;; always an odd sized square 1x1, 3x3, 5x5. A list that matches the
;; number of cells exactly will result in a fully populated square
;; table. Fewer items will cause the corners and edges to be empty. As
;; an example, a list of 13 items will result in a diamond pattern
;; within the grid.
;;
;; The final result is a list of rows in an odd numbered square matrix.
;; That list of rows is then fed to make-vtable to construct a table.
;;
;; There is a read-key loop which then runs in order to intercept
;; input events. Arrows will move around the grid. Return/Enter chooses
;; an item. Esc or C-g exits.
;;
;; The default way of filtering is with an accumulated string. The behavior
;; can be changed with the variable =grid-select-accumulate-filter-string=.
;;
;; Each successive letter narrows the choices, but the list is filtered
;; with a growing string of letters which only matches if the string
;; created by them exists within the choices.
;;
;; The second way, The filter does not accumulate. The first letter narrows
;; the selection, and another letter will narrow it again. This is a bit
;; like =orderless=, the letters do not need to be next to each other to
;; match. It's also a little slow when you know what you want.
;;
;; With a list ='(messages items foo bar baz)=, both methods would
;; narrow the list to ='messages items'= with just the 'e'.
;;
;; With accumulation on, then typing an s would narrow it to 'messages'.
;; With accumulation off,  it would continue to match both.
;;
;; In either case, =backspace= results in returning to the previous selection
;; of choices.
;;
;; At present the search filters the full list each time, using the full
;; filter string. so "es" only looks for "es" as in "messages".
;;
;; To use grid-select insure it is in your load-path and require it.
;;
;; If you prefer buffers to posframe you can turn posframe off with
;; the variable =grid-select-use-posframe= which defaults to =t=.

;; (require 'grid-select)

;; set to nil, if you want to turn it off.
;; (setq grid-select-use-posframe nil)

;; Depending on your prefrences, you may wish to set the variable
;; 'grid-select-accumulate-filter-string' to t. This changes the filtering
;; of the choices to use an accumulated string for each subsequent
;; filter. The default is nil, which searches the current items with a
;; single character.
;;
;; (setq grid-select-accumulate-filter-string t)
;;
;; Grid select has three faces that can be set to whatever you like. There
;; are settings for them. There are just a few faces supplied that should
;; work for light and dark themes.

;; You can also pass faces to =grid-select= when you invoke it so it is easy
;; to create grids that look very different from one another according to use.

;; =grid-select-grid-face= is for all the cells with values. The
;; =grid-select-current-face= is for the cell where the cursor is and the
;; =grid-select-empty-face= is for the empty cells. The empty face tends to
;; work best if it's just the default so that they remain invisible.
;;
;; (setq grid-select-grid-face <my defface>)
;; (setq grid-select-current-face <my highlighted face>)
;; (setq grid-select-empty-face   <my invisible face>)
;;
;; Using grid-select.
;;
;; (setq my-list '(one two three four five))
;;
;; (grid-select :items my-list)
;;
;; You may also wish to change the column width and faces for a specific use.
;;
;; (grid-select :items my-list
;;              :column-width 12
;;              :grid-face 'my-grid-face
;;              :current-face 'my-current-face
;;              :empty-face 'my-empty-face))

;;; Code:

(require 'tabulated-list)
(require 'cl-lib)
(require 'map)
(require 'f)

(defvar grid-select-buffer "*grid-select*")

(defvar grid-select-current-matrix nil
  "The current grid matrix in use.")

(defvar grid-select-item-list-stack nil
  "A stack of list items starting with the list given.
As the list is filtered, the last list is pushed to the stack. A
backspace pops the last list returning to the previous list. The filter
is one character at a time. So that it is an orderless filter.")

(defvar grid-select-accumulate-filter-string nil
  "When true, Accumulate a filter string.
The letters typed will accumulate in a filter string. In usage this
means that when the grid is filtered it will filter for letter
combinations. Typing e will result in a grid with choices that have the
letter e. Typing s next would result in choices which have es.

If this setting is false, the choices will narrow to choices with e
and typing s would narrow that already narrowed selection to choices
which have an s. In either case, typing backspace returns to the
previous list of choices.")

(defvar grid-select-default-col-width 16
  "The default column width to use.")

(defvar grid-select-current-column-width 16
  "The column width of the current table.")

(defvar grid-select-use-posframe nil
  "Use posframe by default or not, > 0 or < 1.")

(defvar grid-select-auto-select nil
  "Automatically take the choice when only one is left.")

(defvar grid-select-table-padding 0
  "The padding for Tabulated-list-padding.")

(defvar grid-select-grid-face 'grid-select-grid-face
  "The face for the populated parts of the grid.")

(defvar grid-select-current-face 'grid-select-current-face
  "The face for the current item in the grid.")

(defvar grid-select-empty-face 'grid-select-empty-face
  "The face for empty cells.")

(defvar grid-select-history-size 1000
  "The size limit for history.")

(defvar grid-select-history-file-name "grid-select-history.el"
  "The filename to save the history.")

(defvar grid-select-history '()
  "The actual list of recent items. Most recent first.")

;; These are to avoid compiler warnings.
;; They aren't available if posframe is not installed.
(defvar grid-select-posframe-workable-p nil
  "The posframe-workable-p function when posframe is installed.")

(defvar grid-select-posframe-show nil
  "The posframe-show function when posframe is installed.")

(defvar grid-select-posframe-hide nil
  "The posframe-delete function when posframe is installed.")

;; (require 'posframe)
;; Check if posframe is available. Use it if so, turn it off otherwise
(if (package-installed-p 'posframe)
    (progn
      (require 'posframe)
      (declare-function 'posframe-workable-p "posframe.el")
      (declare-function 'posframe-show "posframe.el")
      (declare-function 'posframe-poshandler-frame-center "posframe.el")
      (declare-function 'posframe-hide "posframe.el")
      ;; putting a # here causes warnings, better to treat them as symbols.
      (setq grid-select-posframe-workable-p 'posframe-workable-p)
      (setq grid-select-posframe-show 'posframe-show)
      (setq grid-select-posframe-hide 'posframe-hide)
      ;; if it is set already, set it to what it is.
      (setq grid-select-use-posframe (if (not grid-select-use-posframe) 1 grid-select-use-posframe))))

;; a rule for the grid-select buffer to display at the bottom.
(add-to-list 'display-buffer-alist
             '("\\*grid-select\\*" (display-buffer-at-bottom
                                  display-buffer-in-previous-window
                                  display-buffer-in-direction)
               (body-function . select-window)
               (window-height . (lambda (win) (fit-window-to-buffer win 30 7)))
               (window-width .  .40)
               ;; (preserve-size . (nil . t))
               (direction . below)
               (side . right)
               (slot . 1)
               (dedicated . t)
               (window-parameters . ((dedicated . t)
                                     (split-window . #'ignore)
                                     (no-other-window . t)
                                     (mode-line-format . none)))))

;;---------------------------------------------------------------------
;; Tabulated list mode.
;;---------------------------------------------------------------------

(define-derived-mode grid-select-mode
  tabulated-list-mode "grid-select"
  (setq-local tabulated-list-entries 'grid-select-format-entries)
  (setq tabulated-list-padding grid-select-table-padding
        tabulated-list-use-header-line nil
        tabulated-list-sort-key (cons "1" nil)))

;; this isn't actually used. See grid-select-read-keys
(defvar-keymap grid-select-mode-map
  :doc "Local keymap for grid-select."
  :parent tabulated-list-mode-map
  "RET" #'grid-select-get-current-item
  "<right>" #'grid-select-next-column
  "<left>" #'grid-select-previous-column
  "<up>"   #'grid-select-previous-row
  "<down>" #'grid-select-next-row
  "ESC"  #'kill-buffer)

;; Helpers.

(defun grid-select-range (start stop &optional increment)
  "Give a list of numbers in range from START to STOP by INCREMENT.
The default is to increment by 1."
  (let* ((increment (or increment  1))
         (increment (if (eq increment 0) 1 increment))
         (new-start (+ increment start))
         (continue (cond
                    ((> increment 0) (<= new-start stop))
                    ((< increment 0) (>= new-start stop))
                    (t nil))))
    (if continue
        (append (list start)
                (grid-select-range new-start stop increment))
      (list start))))

(defun grid-select-ensure-action (action-list action)
  "This makes sure the ACTION entry is in the ACTION-LIST.
It appends the action item to the action-list if it does not exist.
Returns the action list in any case."
  (let ((action-name (car action)))
    (if (eq 0 (length
               (seq-filter
                (lambda (i) (equal i action-name))
                (map-keys action-list))))
        (append (list action) action-list)
      action-list)))

;;---------------------------------------------------------------------
;; Build a sparce matrix in a spiral from the center.
;;---------------------------------------------------------------------

(defun grid-select-give-next-coord (&optional cons-coord)
  "Give a full sequence of coordinates for a spiral ring.
Given a CONS-COORD, a cons with an X and Y starting with (0 . 0), give
the next coordinate in the sequence of coordintates for that ring.

This resulting list will be used to fill a matrix of empty strings
which are then replaced with the values from the list from the center out.
The basic series is (x,y) -> (y,-x).

Each ring, takes N passes until x = y = (abs x) = (abs y). Each ring
takes multiple passes with transitions at each series of 4."

  (let ((X (if cons-coord
               (cdr cons-coord)
             0))
        (Y (if cons-coord
               (- (car cons-coord))
             0)))

    (cond
     ((not cons-coord) (cons X Y))
     ((and (= X Y 0) ) (cons (+ X 1) 0)) ;; special() for (0 0) Start first ring.
     ((and (> X 0) (> Y 0) (= X Y)) (cons (+ X 1) 0)) ;; start next ring.
     ((and (> X 0) (= Y 0)) (cons X (+ Y 1)))
     ((and (> X 0) (> Y 0) (> X Y)) (cons Y X)) ;; invert for second half.
     ((and (> X 0) (> Y 0) (< X Y)) (cons (+ X 1) Y))
     ((and (> X 0) (> Y 0) (not (< X Y)) (cons Y (+ X 1))))
     (t (cons X Y)))))

(defun grid-select-make-coord-list (items &optional cons-coord)
  "Given a list of ITEMS, create item, coordinate pairs.
CONS-COORD should be a cons with a x and y coordinates. This is
a recursive function, each coordinate is calculated from the last.

When CONS-COORD is given it's value is used to calculate the next
coordinate in the series. This uses give-next-coord which creates cons
of x y coordinates such that they spiral outwards from the center of a
square matrix."
  (let* ((last-coord (or cons-coord
                         (grid-select-give-next-coord)))
         (coord (grid-select-give-next-coord last-coord))
         (this-item (car items))
         (rest-items (cdr items)))

    (if rest-items
        (append (list (cons this-item last-coord))
                (grid-select-make-coord-list rest-items coord))
      (list (cons this-item last-coord)))))

(defun grid-select-find-size (size &optional last-grid-size)
  "Find the grid size needed for a given list SIZE.
goes through a sequence of odd numbers looking for the square
that all the items will fit inside of.
Starts with a size of 1, uses LAST-GRID-SIZE if given."
  (let ((grid-size (if last-grid-size
                       (+ 2 last-grid-size)
                     3)))
    (if (> size (* grid-size grid-size))
        (grid-select-find-size size grid-size)
      grid-size)))

(defun grid-select-populate (offset matrix item-w-coord)
  "Given an OFFSET and MATRIX populate the MATRIX with items.
ITEM-W-COORD is a cons with the item and a cons of it's X Y coordinate.
Modifies the matrix given by replacing entries with the item values.
Used by mapc for the side affect of modifying the matrix."

  ;; 0 indexed. * -1 because otherwise they are inversed.
  (let* ((item (car item-w-coord))
         (x (+ (- offset 1) (cadr item-w-coord)))
         (y  (+ (- offset 1) (* -1 (cddr item-w-coord))))
         (row (nth y matrix)))
    (setf (nth x row) item)))

(defun grid-select-make-matrix (size)
  "Create an empty matrix of SIZE."
  (mapcar (lambda (_) (make-list size "")) (grid-select-range 1 size)))

(defun grid-select-make-grid (items &optional size)
  "Make a grid which holds ITEMS ordering items from the center out.
The grid SIZE should be an odd numbered square such that it always has a
center. Everything looks and behaves better if the minimum size is 3 rather
than 1. Center is both the X and Y offset needed to create 0,0. For instance
in a 3x3 that will be 2,2 and a 5x5 will be 3,3, etc."

  (let* ((item-count (length items))
         (size (or size
                   (grid-select-find-size item-count)))
         (center-offset (ceiling (/ size 2.0)))
         (matrix (grid-select-make-matrix size))
         (items-w-coords (grid-select-make-coord-list items )))

    (setq grid-select-current-matrix matrix)

    (mapc (lambda (item) (grid-select-populate center-offset matrix item))
          items-w-coords)

    matrix))

;;---------------------------------------------------------------------
;; Movement: Where are we in the tabulated-list a where can we go?
;;---------------------------------------------------------------------

(defun grid-select-get-center ()
  "Get the center column/row from the current matrix."
  (floor (/ (length grid-select-current-matrix) 2)))

(defun grid-select-current-row ()
  "Get the current row number from the tabulated-list."
  (or (tabulated-list-get-id)
      (grid-select-get-center)))

(defun grid-select-current-col ()
  "Get the current column number from the tabulated-list."
  (let ((col-num
         (get-text-property
          (point)
          'tabulated-list-column-name)))
    (if col-num
        (string-to-number col-num)
      (grid-select-get-center))))

(defun grid-select-value-a-cote? (&optional vertical horizontal)
  "Return t if the cell to the right has a value.
Takes  values for VERTICAL and HORIZONTAL to decide
which direction to look. Vertical -1 is up, 1 is down,
horizontal -1 is left, 1 is right."

  (let* ((row-num (grid-select-current-row))
         (col-num (grid-select-current-col))
         (matrix-size (- (length grid-select-current-matrix) 1)))

    ;; Trying to move out of the edges.
    (if (or (and (eq row-num 0) (< vertical 0))
            (and (eq row-num matrix-size) (> vertical 0))
            (and (eq col-num 0) (< horizontal 0))
            (and (eq col-num matrix-size) (> horizontal 0)))
        nil

      ;; look for content in the target cell.
      (let* ((test-row-num (if vertical (+ vertical row-num) row-num))
             ;; the actual row in the grid that we want to check.
             (test-row (nth test-row-num grid-select-current-matrix))
             (col-num (if horizontal (+ horizontal col-num) col-num))
             ;; Get the value of the target cell.
             (item (nth col-num test-row)))
        (when (and item
                   (< 0 (length (string-trim (format "%s" item)))))
          t)))))

(defun grid-select-value-right? ()
  "Return t if the cell to the right has a value."
  (grid-select-value-a-cote? 0 1))

(defun grid-select-value-left? ()
  "Return t if the cell to the right has a value."
  (grid-select-value-a-cote? 0 -1))

(defun grid-select-value-up? ()
  "Return t if the cell above has a value."
  (grid-select-value-a-cote? -1 0))

(defun grid-select-value-down? ()
  "Return t if the cell below has a value."
  (grid-select-value-a-cote? 1 0))

(defun grid-select-previous-column ()
  "Go to the previous column if there is a value there."
  (interactive)
  (when (grid-select-value-left?)
    (tabulated-list-previous-column)))

(defun grid-select-next-column ()
  "Go to the next column if there is a value there."
  (interactive)
  (when (grid-select-value-right?)
    (tabulated-list-next-column)))

(defun grid-select-next-row ()
  "Move to the next row down if there is a value there.
Forward line always moves to the first column. This remembers
the column and goes where it should."
  (interactive)
  (if (grid-select-value-down?)
      (let ((column  (grid-select-current-col)))
        (forward-line)
        (tabulated-list-next-column column))))

(defun grid-select-previous-row ()
  "Move to the previous row up if there is a value there.
Forward line always moves to the first column. This remembers
the column and goes where it should."
  (interactive)
  (if (grid-select-value-up?)
      (let ((column (grid-select-current-col)))
        (forward-line -1)
        (tabulated-list-next-column column))))

(defun grid-select-get-current-item ()
  "Return the item value for the current table cell."
  (interactive)
  (let* ((row-num (grid-select-current-row))
         (col-num (grid-select-current-col))
         (row (nth row-num grid-select-current-matrix)))
    (nth col-num row)))

(defun grid-select-move-to-center (size)
  "Move to the center of a table with SIZE."
  (let ((center (floor (/ size 2))))
    (grid-select-move-to center center)))

(defun grid-select-move-to (row col)
  "Move to the cell of ROW COL.

The two moves must be done separately as vtable resets the column to 0
with the vertical movement of forward line. So move to the center row,
then to the center column. I'm not sure why it does that. It doesn't
when moving interactively. I didn't care that much once I figured out
the work-around."
  (goto-char (point-min))
  (mapc (lambda (_) (forward-line))
        (grid-select-range 1 row))

  (mapc (lambda (_) (tabulated-list-next-column))
        (grid-select-range 1 col)))

(defun grid-select-format-entries ()
  "Make a list of ids and fields in the tabulated list format."
  (let ((row-range (1- (length grid-select-current-matrix))))
    (mapcar #'grid-select-format-row
            (grid-select-range 0 row-range))))


;;---------------------------------------------------------------------
;; Formatting and propertizing
;;---------------------------------------------------------------------

(defun grid-select-propertize-cell (value row-num col-num)
  "Propertize a cell VALUE based on ROW-NUM and COL-NUM."
  (grid-select-propertize value row-num col-num))

(defun grid-select-format-row (row-num)
  "Reshape the row indicated by ROW-NUM given a formatted row.
The ID is the row number, followed by a list of propertized values."
  (let* ((row (nth row-num grid-select-current-matrix))
         (col-range (1- (length row)) ))
    (list row-num
          (vconcat
           (mapcar (lambda (col-num)
                     (grid-select-propertize-cell
                      (nth col-num row)
                      row-num col-num))
                   (grid-select-range 0 col-range))))))

(defun grid-select-format-cell-value (value)
  "Center the VALUE in a string according to the column-width."
  (let* ((val (format "%s" value))
         (length-diff (- grid-select-current-column-width (length val)))
         (padding  (if (< 0 length-diff) (/ length-diff 2) 0))
         (front-pad  (make-string (ceiling padding) 32))
         (back-pad  (make-string (floor padding) 32))
         (v-format (format "%%%ss" grid-select-current-column-width)))
    (format v-format (concat front-pad val back-pad))))

(defun grid-select-propertize (value row-num col-num)
  "Format the VALUE to the column width and propertize.
Propertize according to ROW-NUM and COL-NUM."
  (propertize
   (grid-select-format-cell-value value)
   'face (grid-select-get-face row-num col-num value)))

(defun grid-select-get-face (row-num col-num text)
  "Get the desired face for the ROW-NUM and COL-NUM.
TEXT is the value being propertized, and is used to
detect empty cells."
  (let ((current-row (grid-select-current-row))
        (current-col (grid-select-current-col))
        (empty (not (< 0 (length (string-trim (format "%s" text)))))))
    (cond
     (empty grid-select-empty-face)
     ((and (eq row-num current-row)
           (eq col-num current-col))
      grid-select-current-face)
     (t grid-select-grid-face))))

;;---------------------------------------------------------------------
;;  Make the table.
;;---------------------------------------------------------------------

(defun grid-select-make-columns-def (size column-width)
  "Create a vector of SIZE column definitions with COLUMN-WIDTH.
Tabulated list requires column definition which is a list consisting
of a name, a width and a boolean to indicate sorting.
Here the 0 indexed column number is the name."
  (vconcat
   (mapcar (lambda (n)
             (list
              (format "%s" n) column-width nil))
           (grid-select-range 0 (1- size)))))

(defun grid-select-re-render (items matrix-size &optional remember-pos)
  "Re-render the table with a new list of ITEMS according to MATRIX-SIZE.
REMEMBER-POS when we are just re-rendering for movement."
  (grid-select-make-grid items matrix-size)
  (tabulated-list-print remember-pos))

(defun grid-select-make-table (items &optional column-width size)
  "Create and populate a select grid buffer.
PROMPT is a heading, ITEMS is a list of the selection items to
display, COLUMN-WIDTH is an overiding column width from the default.
Also carrying forward any fonts that may have been \='setq-local\='.
SIZE indicates the desired size over the calculated size."
  (let* ((grid-select-grid (grid-select-make-grid items size))
         (grid-face    grid-select-grid-face)
         (current-face grid-select-current-face)
         (empty-face   grid-select-empty-face)
         (auto-select  grid-select-auto-select)
         (size (length grid-select-grid))
         (column-width (or column-width
                           grid-select-default-col-width))
         (columns (grid-select-make-columns-def
                   size
                   column-width)))

    (setq grid-select-current-column-width column-width)

    (setq tabulated-list-format columns)
    (grid-select-mode)
    (use-local-map grid-select-mode-map)

    ;; reset the local fonts locally for here.
    ;; They get lost otherwise.
    (setq-local grid-select-grid-face grid-face)
    (setq-local grid-select-current-face current-face)
    (setq-local grid-select-empty-face empty-face)
    (setq-local grid-select-empty-face empty-face)
    (setq-local grid-select-auto-select auto-select)

    (tabulated-list-print)
    (grid-select-move-to-center size)))

;;---------------------------------------------------------------------
;; The grid-select interactive functions.
;;---------------------------------------------------------------------

(cl-defun grid-select (&key items action action-list
                            column-width
                            grid-face
                            current-face
                            empty-face
                            posframe
                            history-key
                            current-item
                            auto-select
                            continue
                            use-completing-read)
  "Grid-select, to create a selection grid.
An alternative to select lists. Provides a selection list as a grid
and returns the choice.

ITEMS is a list of strings or symbols to choose from. ITEMS may be nil,
if an ACTION-LIST is provided. If neither are provided `grid-select'
does nothing. ACTION is a function to call with choice.

ACTION-LIST is an alist of key values in a cons, where the values are
functions that take no arguments.

The keys in the ACTION-LIST will be appended to the item-list. This will
cause them to always be on the outer edges of the `grid-select'. When
chosen the function associated with the key will be called. If there is
no match in the action-list, and there is an ACTION function defined, it
will be called with the value of the selection. In all cases the choice
is returned.

Use COLUMN-WIDTH if given.

GRID-FACE, CURRENT-FACE and EMPTY-FACE will over-ride the default faces.

USE-COMPLETING-READ says to use completing read to present the lists instead
of using a grid.

POSFRAME overides the setting in \='grid-select-use-posframe\='. If it is greater
than 0 a posframe will be used, if 0 or less a buffer will be displayed.

HISTORY KEY is a key to use for values when saving selection history and
ordering items in recently selected order. If no key is specified no
history is kept and Items will be given in their original order.

CURRENT-ITEM is the value of the currently used item in the select-list.
For buffers that would be the buffer name of the current buffer.
Or the `persp-name' of the current perspective for instance.

AUTO-SELECT true causes `grid-select' to automatically select the last
item if filtering has reduced it to one non-nil item.

CONTINUE true causes grid select continue listening for input if a
selection has an action. If there is no action, `grid-select' returns
the choice. Otherwise grid select continues until cancelled."
  (interactive)
  (let* ((items (or items '()))
         (items (grid-select-recent-list-order items history-key current-item))
         (action-list (or action-list '()))
         (posframe (or posframe grid-select-use-posframe))
         (all-items (append items (map-keys action-list)))
         (choice-fn (grid-select-create-process-choice-fn
                     action action-list history-key)))

    (when (< 0 (length all-items))
      (grid-select--process-grid-select all-items
                             :column-width column-width
                             :grid-face grid-face
                             :current-face current-face
                             :empty-face empty-face
                             :posframe posframe
                             :auto-select auto-select
                             :continue continue
                             :process-choice-fn choice-fn
                             :use-completing-read use-completing-read))))

(defun grid-select-create-process-choice-fn (action action-list history-key)
  "Create a lambda function which takes a selection and processes it.
according to ACTION, ACTION-LIST and HISTORY-KEY.
CHOICE is the selection to process, ACTION is the action function,
ACTION-LIST is the list of actions and their keys.  HISTORY-KEY is
the key to save the choice under.

If the choice is found in the action-list the function will be called.
otherwise if there is an action function that will be called. If there
is a history-key the choice will be saved in history. Returns t if an
action was called and nil otherwise."

  (lambda (choice)
    (if choice
        (let ((al-action
               (cdar
                (map-filter
                 (lambda (k v)
                   (if (equal k choice) v))
                 action-list))))

          (grid-select-save-history choice history-key)

          (condition-case err
              (cond
               (al-action  (funcall al-action))
               (action  (funcall action choice)))
            (error
             (message "%s" (error-message-string err))))

          (or al-action action))
      nil)))

(cl-defun grid-select--process-grid-select (items &key column-width
                                       grid-face current-face empty-face
                                       posframe auto-select continue
                                       process-choice-fn
                                       keep-item-stack
                                       size posframe
                                       use-completing-read)

  "Handle calls to create a selection grid using ITEMS.
Uses process-choice-fn to handle actions and saving of choice history.

USE-COMPLETING read says to use completing read to present the lists
instead of using a grid.

If CONTINUE is true, recurses until the choice is not, or there was no
action. The new item list is popped from the stack. Read-keys pushed the
last selection list on the stack before terminating.

SIZE is used to force or keep a grid size.

KEEP-ITEM-STACK tells the read-keys function to keep it's item-stack.
Size is given to `grid-select--grid-select' so that the new table will be the
same size as the last table.

This gives the appearance of `grid-select' saving state.

See the doc for `grid-select' function for explanations of COLUMN-WIDTH,
GRID-FACE, CURRENT-FACE EMPTY-FACE POSFRAME and AUTO-SELECT."

  ;; This is wack. Save the currently selected frame so we can return to
  ;; it after posframe is done. Otherwise the next posframe will be
  ;; unusable. After the first posframe, the selected frame will be a
  ;; minibuffer which absolutely does not work. The workable function
  ;; saves us by just not allowing the attempt. We get through
  ;; the gate by saving our starting frame and returning to it
  ;; each time.

  (let* ((current-frame (selected-frame))
         (choice (if use-completing-read
                     (grid-select--list-select items)
                   (grid-select--grid-select items
                                  :column-width column-width
                                  :grid-face grid-face
                                  :current-face current-face
                                  :empty-face empty-face
                                  :posframe posframe
                                  :auto-select auto-select
                                  :size size
                                  :keep-item-stack keep-item-stack)))

         ;; I was hoping I could focus the correct buffer/window/frame.
         ;; then return to the posframe.  But it's complicated even when
         ;; it works I've then lost the posframe. I think I need to step
         ;; further back if I want to keep a posframe and continue using
         ;; it for subsequent calls without blinking inbetween.

         ;; (when choice
         ;;   (grid-select-funcall-with-frame
         ;;    buffer
         ;;    process-choice-fn choice))

         (_ (select-frame current-frame))

         (processed-action (funcall process-choice-fn choice)))


    (cond
     ((not choice) (grid-select-terminate-grid choice posframe))  ;; quit.

     ;; recurse to continue.
     ((and processed-action continue)
      (grid-select--process-grid-select (pop grid-select-item-list-stack)
                             :size (length grid-select-current-matrix)
                             :keep-item-stack t
                             :column-width column-width
                             :grid-face grid-face
                             :current-face current-face
                             :empty-face empty-face
                             :posframe posframe
                             :auto-select auto-select
                             :continue continue
                             :process-choice-fn process-choice-fn
                             :use-completing-read use-completing-read))

     (t (grid-select-terminate-grid choice posframe)))))


(defun grid-select-terminate-grid (choice posframe)
  "Quit the buffer and return the CHOICE Quit window if not POSFRAME.

It will try come here multiple times, if allowed, as the recursion
unwinds. So we have to check that we are in our buffer. A `quit-window'
is not sufficient we need to kill the buffer before it behaves well. either
way terminates the recursion unwinding also. Not sure why `quit-window' t
doesn't work as well as `kill-buffer'."
  (let* ((posframe (or posframe grid-select-use-posframe))
         (posframe (if (and posframe (booleanp posframe))
                       1 posframe)))
    (message "terminate-grid posframe: %d logic: %s"
             posframe (and posframe (> 1 posframe)))
    (when (and posframe (> 1 posframe))
      (message "Current buffer %s" (current-buffer))
      (when (get-buffer grid-select-buffer)
        (kill-buffer grid-select-buffer)
        ;;(quit-window t)
        )))
  choice)

(cl-defun grid-select--grid-select (items &key column-width
                               grid-face current-face empty-face
                               posframe auto-select
                               keep-item-stack
                               size)

  "Create a buffer and make the grid select menu.

Use COLUMN-WIDTH if given. GRID-FACE, CURRENT-FACE and EMPTY-FACE will
over-ride the default faces. If POSFRAME is given, that will overide the
setting in \='grid-select-use-posframe\='. If it is greater than 0 a posframe will
be used, if 0 or less a buffer will be displayed. ITEMS are arranged
within the grid from the center outward.

Process-choice-fn is a function which will call any actions needed and
save the choice to history as needed. It returns t if an action was
called or nil if there was no action."
  (interactive)

  (let* ((grid-face    (or grid-face grid-select-grid-face))
         (current-face (or current-face grid-select-current-face))
         (empty-face   (or empty-face grid-select-empty-face))
         (column-width (or column-width grid-select-default-col-width))
         (_ (message "posframe came in as: %d" (if posframe posframe -888)))
         (posframe (grid-select-possibool posframe))
         (_ (message "posframe possibool: %d" (if posframe posframe -444)))
         ;; Normalize to -1 or 1.
         (use-posframe (cond
                        ((not (display-graphic-p)) -1)
                        ((not posframe) grid-select-use-posframe)
                        ((< 1 posframe) 1)
                        ((> 0 posframe) -1)
                        (t    grid-select-use-posframe)))
         (_ (message "use-posframe: %d" use-posframe))
         (auto-select (grid-select-possibool auto-select))
         ;; normalize to nil or true.
         (auto-select  (cond
                        ((not auto-select) grid-select-auto-select)
                        ((> 1 auto-select) nil)
                        ((< 0 auto-select) t)
                        (t grid-select-auto-select))))


    ;; This code used to delete the buffer and start over. That does not
    ;; work, nor does using posframe-delete. both will end with a
    ;; recursive delete of all buffers in the frame. So don't do it. So
    ;; we reuse the buffer, and we hide the frame. The buffer view,
    ;; quits the window.
    ;;
    ;; After the first time, it'll be read-only So change that so we can
    ;; erase it and and refill it with the tabulated list.

    (set-buffer (get-buffer-create grid-select-buffer))
    (setq-local buffer-read-only nil)
    (erase-buffer)

    (setq-local grid-select-grid-face grid-face)
    (setq-local grid-select-current-face current-face)
    (setq-local grid-select-empty-face empty-face)
    (setq-local grid-select-auto-select auto-select)

    (message "doing posframe? %d logic: %s" use-posframe (> use-posframe 0))
    (if (> use-posframe 0)
        (grid-select-posframe items column-width size)
      (grid-select-buffer items column-width size))

    ;; Set them again, because if its not posframe, They got wiped. So
    ;; reset them so re-render will have them, when read keys loops.
    (setq-local grid-select-grid-face grid-face)
    (setq-local grid-select-current-face current-face)
    (setq-local grid-select-empty-face empty-face)
    (setq-local grid-select-default-col-width column-width)
    (setq-local grid-select-auto-select auto-select)

    (grid-select-read-keys items nil keep-item-stack)))

(defun grid-select--list-select (items)
  "Use completing read instead of `grid-select'.

ITEMS will be listed as usual by completing read."
  (interactive)
  (intern (completing-read "" items nil t)))

(defun grid-select-possibool (possible-bool)
  "Test when someone gives a POSSIBLE-BOOL.
Test for t when setting posframe or auto-select
We must guess that they want to turn it on, It is
a numeric choice so that the option can also turn it off."
  (if (and possible-bool
           (not (numberp possible-bool)))
      (progn
        (message "Grid-select: Expecting a number, Assuming a 1.")
        1)
    possible-bool))

(defun grid-select-buffer (items &optional column-width size)
  "Create a buffer and make the grid.
ITEMS are arranged within the grid from the center outward.

The COLUMN-WIDTH for the table may also be specified. Optional
argument SIZE is to over-ride the calculated size of the grid."
  (display-buffer (current-buffer))
  (grid-select-make-table items column-width size)
  (grid-select-mode))

;;---------------------------------------------------------------
;; A chained grid-select Shows how the selected-frame is all wrong and
;; posframe stops working with chained grids. Leaving here, so I can ask
;; the dev to take a look at the posframe usage here.
;; process-select-grid above saves the selected frame and resets it
;; after every grid.  Elisp> (grid-select-foo)
;;

(defun grid-select-foo (&optional posframe)
  "Give a simple grid that calls another grid with its selection.
Passes POSFRAME along. Greater than 0 is posframe, < 1 is a buffer.
Defaults to posframe."
  (let ((posframe (or posframe 1)))
    (grid-select :items '(one two three four five)
                 :action (apply-partially 'bar posframe)
                 :posframe posframe)))

(defun grid-select-bar (posframe foo)
  "Presents a select grid of FOO plus six, seven, eight.
POSFRAME > 0 is posframe,  < 1 is buffer."
  (grid-select :items (append (list foo) '(six seven eight))
               :posframe (or posframe 1)))

;; (defun posframe-workable-p ()
;;   "Test posframe workable status."
;;   (and (>= emacs-major-version 26)
;;        (not noninteractive)
;;        (not emacs-basic-display)
;;        (or (display-graphic-p)
;;            (featurep 'tty-child-frames))
;;        (eq (frame-parameter (selected-frame) 'minibuffer) 't)))

(defun grid-select-print-posframe-workable ()
  "Print the posframe-workable test values."
  (message "not non-interactive %s\n not-basic-display %s\n"
           (not noninteractive) (not emacs-basic-display))
  (message "display-graphic-p %s or child %s"
           (display-graphic-p) (featurep 'tty-child-frames))
  (message "frame-parameter selected-frame minibuffer %s"
           (frame-parameter (selected-frame) 'minibuffer) )
  (message "Current frame %s" (selected-frame)))
;;---------------------------------------------------------------


(defun grid-select-posframe (items &optional column-width size)
  "Create a buffer and make the grid in a posframe.
ITEMS are arranged within the grid from the center outward.

The COLUMN-WIDTH for the table may also be specified. Optional
argument SIZE is to over-ride the calculated size of the grid."

  ;; This will delete the current 'main' frame of perspective killing
  ;; all buffers and leaving no trace.
  ;;;(delete-frame posframe--frame)

  ;; Second time through in a chained grid-select the posframe
  ;; cannot be reused. We save the selected frame and reset it
  ;; up above around each --grid-select.
  ;; (print-posframe-workable)
  (when (funcall grid-select-posframe-workable-p)  ;(posframe-workable-p)

    (grid-select-make-table items column-width size)

    ;; refresh the frame every .025 seconds.
    ;; Recursive calls to select-grid were too fast
    ;; The frame would sometimes be two narrow and cause wrapping
    ;; It was very ugly.
    (select-frame
     (funcall grid-select-posframe-show grid-select-buffer
              :refresh .025
              :cursor nil
              :poshandler 'posframe-poshandler-frame-center))

    (grid-select-move-to-center (length grid-select-current-matrix))))

(defun grid-select-read-keys (items &optional filter-string keep-item-stack)
  "Read keyboard events and do the right things.
ITEMS and FILTER-STRING are used to re-render when filtering is used.
Arrow keys, Return and Escape or Ctrl-g to move and choose and cancel.

KEEP-ITEM-STACK is used for recursive select-grids or read-keys. It so
that they can maintain the state of the item-list stack across calls.

Characters typed append to a FILTER-STRING which causes the table
to be filtered and re-rendered. Backspace shortens the FILTER-STRING
and causes a re-render as well. Recurses until a choice is made or
the `grid-select' is cancelled."

  ;; This is auto select. bypass read-key and emulate a return (13)
  (let* ((last-item-selected (if (and grid-select-auto-select ;; auto-select is on.
                                      (equal 1 (length items))  ;; There is only one.
                                      (car items))
                                 t nil))) ;; its not nil.

    (when (not keep-item-stack)
      (setq grid-select-item-list-stack nil))

    ;; short circuit for auto-select.
    (let* ((event (if last-item-selected 13
                    (read-key)))

           (_ (cond
               ((eq event 'right) (grid-select-next-column))
               ((eq event 'left) (grid-select-previous-column))
               ((eq event 'up) (grid-select-previous-row))
               ((eq event 'down) (grid-select-next-row))))

           (moved (if (or (eq event 'right)
                          (eq event 'left)
                          (eq event 'up)
                          (eq event 'down))
                      t
                    nil))

           (quit  (if (or (equal event 27)  ; Esc, C-g
                          (equal event 7))
                      t nil))

           (choice (if (eq event 13)
                       (grid-select-get-current-item) ; return
                     nil))

           ;; add a character to filter by.
           (new-filter-string (if (and (characterp event)
                                       (> event 31)
                                       (< event 127))
                                  (concat filter-string (string event))
                                filter-string))

           ;; subtract a character to filter by. pop later...
           (new-filter-string (if (eq event 127)    ; Backspace
                                  (grid-select-shorten-filter filter-string)
                                new-filter-string))

           ;; get the new item list or not.
           ;; pop the last one if we have a backspace.
           ;; filter it if we have a new, longer, filter string.
           (new-items (cond
                       ((eq event 127)
                        (if (> (length grid-select-item-list-stack) 0)
                            (pop grid-select-item-list-stack)
                          items))

                       ((and (> (length new-filter-string) 0)
                             (> (length new-filter-string)
                                (length filter-string)))
                        (grid-select-filter items new-filter-string))

                       (t items)))

           ;; reset the filter string if we aren't accumulating it.
           (new-filter-string (if grid-select-accumulate-filter-string
                                  new-filter-string
                                nil)))

      ;; We have a different list.
      ;; Or we have moved.
      ;;
      ;; push the last list if the new one is shorter.
      ;; We give the new-items to the recursion.
      ;; re-render with the new list, keeping the grid size.
      (grid-select-maybe-re-render moved items new-items)

      (cond
       (quit (grid-select-terminate-read choice new-items))
       ;; selected
       (choice (grid-select-terminate-read choice new-items))
       ;; as usual
       (t (grid-select-read-keys new-items
                                 new-filter-string t) )))))

(defun grid-select-terminate-read (choice items)
  "Save the last ITEMS list as needed, kill the buffer, return CHOICE.
Only save if there is more than one item and the length of the top
list on the stack is different from the current item-list.

ie. someone filtered, and then arrowed to a selection."
  (when (and (< 1 (length items))
             (not
              (equal (length items)
                     (length (car grid-select-item-list-stack)))))
    (push items grid-select-item-list-stack))

  ;; We conditionally quit the buffer window later.
  (when grid-select-posframe-hide
    (funcall grid-select-posframe-hide grid-select-buffer))

  choice)

(defun grid-select-filter (item-list filter)
  "Filter a ITEM-LIST using a FILTER string.
if an item has the FILTER substring in it, it will remain in the
list. Insures that the values are strings when it searches them."
  (if filter
      (delete nil
              (mapcar (lambda (x)
                        (if (string-search filter (format "%s" x))
                            x
                          nil))
                      item-list))
    item-list))

(defun grid-select-shorten-filter (filter-string)
  "Shorten the FILTER-STRING by one character."
  (when (> (length filter-string) 0)
    (substring filter-string 0
               (1- (length filter-string)))))

(defun grid-select-maybe-re-render (moved items new-items)
  "Re-render as needed.
if MOVED or the ITEMS are not the same as the NEW-ITEMS."

  (when (or moved
            (not (eq items new-items)))

    (when (> (length items) (length new-items))
      (push items grid-select-item-list-stack))

    (when (not moved)
      (grid-select-move-to-center (length grid-select-current-matrix)))

    (grid-select-re-render new-items (length grid-select-current-matrix) t)))

;;---------------------------------------------------------------------
;; Item list history, order by most recent.
;;---------------------------------------------------------------------

(defun grid-select-some-intersection-pred (value test-list)
  "Find if VALUE is in TEST-LIST return it if so."
  (cl-some (lambda (y)
             (when (equal y value)
               y))
           test-list))

(defun grid-select-ordered-intersection (olist test-list)
  "Return a list that is the intersection of the two lists.
Returns the same order as the OLIST. Tests each entry of OLIST
against the contents of TEST-LIST."
  (delete nil
          (mapcar (lambda (x)
                    (grid-select-some-intersection-pred x test-list))
                  olist)))

(defun grid-select-format-cons (property)
  "Format a configuration PROPERTY with quotes or not.
Name, status, and type are single words and are fine without
quotes. It's probably only aesthetic but I like pretty data."
  (format "(%s . \"%s\")"
          (car property) (cdr property) ))

(defun grid-select-format-setq-list (name cons-list)
  "Format a setq NAME for a stringified list of things, given by FN.
Argument CONS-LIST is a list of cons to be printed with values quoted."
  (concat
   (format
    "(setq %s \n'(" name)
   (mapconcat #'grid-select-format-cons cons-list)
   "\n))\n\n"))

(defun grid-select-persist-history (var-name history file-name size)
  "Persist the buffer history in the \='user-emacs-directory\='.
Creates an elisp file named FILE-NAME in the \='emacs-user-directory\='
with the HISTORY set to VAR-NAME."
  (with-temp-file (grid-select-history-file file-name)
    (insert
     (format
      ";;; %s --- The list-history  -*- lexical-binding:t -*-\n"
      file-name)

     ";;; Commentary: The save of history for recent list ordering.\n"
     ";;; Code:\n"
     (grid-select-format-setq-list var-name
                        (take size (seq-uniq history)))

     (format ";;; %s ends here." file-name))))

(defun grid-select-history-file (file-name)
  "Return the full path to the buffer history FILE-NAME."
  (expand-file-name file-name user-emacs-directory) )

(defun grid-select-load-history (file-name)
  "Load the history in FILE-NAME if it exists."
  (let ((file-name (grid-select-history-file file-name)))
    (when (f-file? file-name)
      (load file-name))))

(defun grid-select-get-history (key)
  "Retrieve the list of history values for KEY."
  (map-values
   (seq-uniq (map-filter (lambda (k _) (equal key k)) grid-select-history))))

(defun grid-select-maybe-move-first-to-last (items test-item)
  "If TEST-ITEM matches the first item in ITEMS move it to the end."
  (if (and test-item
           (equal test-item (car items)))
      (append (cdr items)
              (list (car items)))
    items))

(defun grid-select-recent-list-order (item-list history current-item)
  "Order the ITEM-LIST, by HISTORY, most recent first.
CURRENT-ITEM will be moved to the end of the list if it appears
at the beginning."
  (let* ((item-history (grid-select-get-history history))
         (full-list (seq-uniq (append item-history item-list)))
         (intersection (grid-select-ordered-intersection full-list item-list))
         (recent-list (grid-select-maybe-move-first-to-last intersection current-item)))
    recent-list))

(defun grid-select-save-history (item key)
  "Save the item to the history variable.
The ITEM will will be stored in a cons with it's KEY.
This will save any action names as well but those
will never appear in a buffer list, so will always
fall out when getting the list ordered by most recent."
  (when (and item key)
    (setq grid-select-history (append (list (cons key (format "%s" item)))
                           grid-select-history))
    (grid-select-persist-history
     "grid-select-history"
     grid-select-history
     grid-select-history-file-name
     grid-select-history-size))
  item)

(grid-select-load-history grid-select-history-file-name)

;;---------------------------------------------------------------------
;;  Testing.
;;---------------------------------------------------------------------

;; (setq item-list1 '(one))
;; (setq item-list2 '(one two))
;; (setq item-list3 '(one two three four five))
;; (setq item-list4 '(one two three four five six seven))
;; (setq item-list5 '(one two three four five six seven eight nine))

;; (setq item-list6 '(one two three four five six seven eight nine
;;  ten eleven twelve thirteen))

;; (setq item-list7 '(one two three four five six seven eight nine ten
;;  eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen
;;  nineteen twenty))

;; (setq item-list8 '(one two three four five six seven eight
;;  nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen
;;  eighteen nineteen twenty twenty-one twenty-two twenty-three
;;  twenty-four))

;; (setq item-list9 '(one two three four five six seven eight nine ten
;;  eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen
;;  nineteen twenty twenty-one twenty-two twenty-three twenty-four
;;  twenty-five twenty-six twenty-seven twenty-eight twenty-nine))

(defun grid-select-test (&optional items)
  "A test of `grid-select' which takes an optional list of ITEMS."
  (interactive)
  (let ((items
         (or items
             '(twas brillig and the slithy toves did gyre and gimble
                    in the wabe all mimsy were the borogoves and the
                    mome raths outgrabe))))

    (message "grid-select-test : %s"
             (grid-select :items items :column-width 20 :posframe 0))))

(defun grid-select-test-posframe (&optional items)
  "A test of `grid-select' which takes an optional list of ITEMS."
  (interactive)
  (let ((items
         (or items
             '(twas brillig and the slithy toves did gyre and gimble
                    in the wabe all mimsy were the borogoves and the
                    mome raths outgrabe))))

    (message "grid-select-test : %s"
             (grid-select :items items :posframe 1))))

(defun grid-select-test-fonts (&optional items)
  "A test of `grid-select' which takes an optional list of ITEMS."
  (interactive)
  (let ((items
         (or items
             '(twas brillig and the slithy toves did gyre and gimble
                    in the wabe all mimsy were the borogoves and the
                    mome raths outgrabe))))

    (message "grid-select-test : %s"
             (grid-select :items items))))

;;---------------------------------------------------------------------
;;  Display-buffer-alist for the buffer view of grid select.
;;---------------------------------------------------------------------

;; add to the display-buffer alist so the buffer grid-select will
;; choose to display at the bottom.
(add-to-list 'display-buffer-alist
             '(("\\*grid-select\\*"
                (display-buffer-at-bottom)
                (dedicated . t)
                (window-height . (lambda (win) (fit-window-to-buffer
                                           win
                                           (floor (frame-height) 5))) ))))

;;---------------------------------------------------------------------
;;  Faces
;;---------------------------------------------------------------------

;;---------------------------------------------------------------------
;; The default face with height 1.4. Much larger.

(defface grid-select-current-faceL
  '((((background dark)) (:background "#999932327777"
                          :foreground "#77EEEE"
                          :weight extra-bold
                          :height 1.4))
    (t                   (:background "MediumAquamarine")))
  "*Face (Larger) used for cell at current position in Grid-select."
  :group 'grid-select)

(defface grid-select-grid-faceL
  '( (((class color) (min-colors 88) (background light))
      :background "#ddddff"
      :height 1.4)
     (((class color) (min-colors 88) (background dark))
      :background "#222244"
      :foreground "#99BBCC"
      :height 1.4))
  "Face (Larger) used for cell values in Grid-select."
  :group 'grid-select)

(defface grid-select-empty-faceL
  '((t :inherit default :height 1.4))
  "Face (Larger) for the empty cells in Grid-select."
  :group 'grid-select)

;;---------------------------------------------------------------------
;; The default face with default font size.

(defface grid-select-current-face
  '((((background dark)) (:background "#999932325555"
                          :foreground "#77EEEE"
                          :weight extra-bold))
    (t                   (:background "MediumAquamarine")))
  "*Face used for cell at current position in Grid-select."
  :group 'grid-select)

(defface grid-select-grid-face
  '( (((class color) (min-colors 88) (background light))
      :background "#ddddff")
     (((class color) (min-colors 88) (background dark))
      :background "#222244"
      :foreground "#99BBCC"))
  "Face used for cell values in Grid-select."
  :group 'grid-select)

(defface grid-select-empty-face
  '((t :inherit default))
  "Face for the the empty cells in Grid-select."
  :group 'grid-select)

;;---------------------------------------------------------------------
;; A set of faces for actions which need caution.
;; used by gs-fun-kill-buffers and persp-topics-persp-kill

(defface grid-select-current-warning-face
  '((((background dark)) (:foreground "red"
                          :background "#555532323333"
                          :weight extra-bold
                          :height 1.2))
    (t                   (:background "MediumAquamarine")))
  "*Face used for cell at current position in Grid-select."
  :group 'grid-select)

(defface grid-select-grid-warning-face
  '( (((class color) (min-colors 88) (background light))
      :foreground "yellow"
      :background "#ddddff"
      :weight bold
      :height 1.2)
     (((class color) (min-colors 88) (background dark))
      :foreground "yellow"
      :weight bold
      :background "#440000"
      :height 1.2))
  "Face used for cell values in Grid-select."
  :group 'grid-select)

(defface grid-select-empty-warning-face
  '((t :inherit default :height 1.2))
  "A cautionary face for the the empty cells in Grid-select."
  :group 'grid-select)

;; larger font used by persp-topics-persp-kill

(defface grid-select-current-warning-faceL
  '((((background dark)) (:foreground "red"
                          :background "#555532323333"
                          :weight extra-bold
                          :height 1.4))
    (t                   (:background "MediumAquamarine")))
  "*Face used for cell at current position in Grid-select."
  :group 'grid-select)

(defface grid-select-grid-warning-faceL
  '( (((class color) (min-colors 88) (background light))
      :foreground "yellow"
      :weight bold
      :background "#ddddff"
      :height 1.4)
     (((class color) (min-colors 88) (background dark))
      :foreground "yellow"
      :weight bold
      :background "#440000"
      :height 1.4))
  "Face used for cell values in Grid-select."
  :group 'grid-select)

(defface grid-select-empty-warning-faceL
  '((t :inherit default :height 1.4))
  "A cautionary face for the the empty cells in Grid-select."
  :group 'grid-select)

;;---------------------------------------------------------------------
;; used by gs-fun for buffer switching

(defface grid-select-current-face1
  '((((background dark)) (:background "#264426"
                          :foreground "goldenrod"
                          :weight extra-bold
                          :height 1.2))
    (t                   (:background "MediumAquamarine")))
  "*Face used for cell at current position in Grid-select."
  :group 'grid-select)

(defface grid-select-grid-face1
  '( (((class color) (min-colors 88) (background light))
      :background "#ddddff"
      :height 1.2)
     (((class color) (min-colors 88) (background dark))
      :background "#226022"
      :foreground "wheat"
      :height 1.2))
  "Face (Larger) used for cell values in Grid-select."
  :group 'grid-select)

(defface grid-select-empty-face1
  '((t :inherit default :height 1.2))
  "Face (Larger) for the empty cells in Grid-select."
  :group 'grid-select)

;; Same faces in the default font size.

(defface grid-select-current-face1-default
  '((((background dark)) (:background "#224422"
                          :foreground "goldenrod"
                          :weight extra-bold))
    (t                   (:background "MediumAquamarine")))
  "*Face used for cell at current position in Grid-select."
  :group 'grid-select)

(defface grid-select-grid-face1-default
  '( (((class color) (min-colors 88) (background light))
      :background "#ddddff")
     (((class color) (min-colors 88) (background dark))
      :background "#112211"
      :foreground "wheat"))
  "Face (Larger) used for cell values in Grid-select."
  :group 'grid-select)

(defface grid-select-empty-face1-default
  '((t :inherit default))
  "Face (Larger) for the empty cells in Grid-select."
  :group 'grid-select)

;;---------------------------------------------------------------------
;; not used by anyone.

(defface grid-select-current-face2
  '((((background dark)) (:background "#445566"
                          :foreground "#CCAA99"
                          :weight extra-bold
                          :height 1.4))
    (t                   (:background "goldenrod")))
  "*Face used for cell at current position in Grid-select."
  :group 'persp-topics)

(defface grid-select-grid-face2
  '( (((class color) (min-colors 88) (background light))
      :background "#ddddff"
      :height 1.4)
     (((class color) (min-colors 88) (background dark))
      :background "#332233"
      :foreground "wheat"   ;;"#99BBAA"
      :height 1.4))
  "Face (Larger) used for cell values in Grid-select."
  :group 'grid-select)

(defface grid-select-empty-face2
  '((t :inherit default :height 1.4))
  "Face (Larger) for the empty cells in Grid-select."
  :group 'grid-select)

;;---------------------------------------------------------------------
;; Used by persp topics and topic templates

(defface grid-select-empty-face3
  '((t :inherit default :height 1.4))
  "Face for the the empty cells in Grid-select."
  :group 'grid-select)

(defface grid-select-current-face3
  '((((background dark)) (:background "#999932327777"
                          :foreground "#77EEEE"
                          :weight extra-bold
                          :height 1.4)) ; ~ burgundy / dark magenta
    (t                   (:background "MediumAquamarine")))
  "*Face (Larger) used for cell at current position in Grid-select."
  :group 'grid-select)

(defface grid-select-grid-face3
  '( (((class color) (min-colors 88) (background light))
      :background "#ddddff"
      :height 1.4)
     (((class color) (min-colors 88) (background dark))
      :background "#222244"
      :foreground "#99BBCC"
      :height 1.4))
  "Face (Larger) used for cell values in Grid-select."
  :group 'grid-select)

;;---------------------------------------------------------------------
;; Used by persp-switch

(defface grid-select-current-face4
  '((((background dark)) (:background "#555532325555"
                          :foreground "MediumAquamarine"
                          :weight extra-bold
                          :height 1.4))
    (t                   (:background "MediumAquamarine")))
  "*Face used for cell at current position in Grid-select."
  :group 'grid-select)

(defface grid-select-grid-face4
  '( (((class color) (min-colors 88) (background light))
      :background "#ddddff"
      :height 1.4)
     (((class color) (min-colors 88) (background dark))
      :background "#331144"
      :foreground "wheat"   ;;"#99BBAA"
      :height 1.4))
  "Face (Larger) used for cell values in Grid-select."
  :group 'grid-select)

(defface grid-select-empty-face4
  '((t :inherit default :height 1.4))
  "Face (Larger) for the empty cells in Grid-select."
  :group 'grid-select)

(provide 'grid-select)
;;; grid-select.el ends here.
