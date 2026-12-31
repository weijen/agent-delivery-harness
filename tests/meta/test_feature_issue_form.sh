#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"
FORM=".github/ISSUE_TEMPLATE/feature.yml"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

fail() {
	printf 'feature-issue-form: %s\n' "$*" >&2
	exit 1
}

[ -f "$FORM" ] || fail "missing ${FORM}"

awk '
	function flush() {
		if (item_type == "textarea" && id != "") {
			printf "%s\t%s\t%s\t%s\t%s\t%s\n", id, item_type, label, required, description, placeholder
		}
	}
	$0 == "body:" { in_body=1; next }
	in_body && /^  - type:/ {
		flush()
		item_type=$3
		id=label=""
		required="optional"
		description=placeholder="missing"
		next
	}
	in_body && item_type == "textarea" && /^    id:/ { id=$2; next }
	in_body && item_type == "textarea" && /^      label:/ {
		label=$0
		sub(/^      label:[[:space:]]*/, "", label)
		next
	}
	in_body && item_type == "textarea" && /^      description:/ {
		description="present"
		next
	}
	in_body && item_type == "textarea" && /^      placeholder:/ {
		placeholder="present"
		next
	}
	in_body && item_type == "textarea" && /^      required:/ { required=$2; next }
	END { flush() }
' "$FORM" >"$TMP_DIR/fields.tsv"

expected_ids="$(printf '%s\n' goal context acceptance out_of_scope sensors notes)"
actual_ids="$(cut -f1 "$TMP_DIR/fields.tsv")"
[ "$actual_ids" = "$expected_ids" ] \
	|| fail "textarea fields must include Goal before Context and preserve existing fields"

assert_field() {
	local id="$1" label="$2" required="$3"
	awk -F '\t' -v id="$id" -v label="$label" -v required="$required" '
		$1 == id {
			found=1
			if ($2 != "textarea" || $3 != label || $4 != required) exit 1
			if (id == "goal" && ($5 != "present" || $6 != "present")) exit 1
		}
		END { if (!found) exit 1 }
	' "$TMP_DIR/fields.tsv" || fail "field contract failed for ${id}"
}

assert_field goal Goal true
assert_field context Context true
assert_field acceptance "Acceptance criteria" true
assert_field out_of_scope "Out of scope" optional
assert_field sensors Sensors true
assert_field notes "Notes / open questions" optional

{
	printf 'goal\t%s\n' 'A user can create a project and see its name on the project overview.'
	printf 'context\t%s\n' 'Project creation is in scope for this release.'
	printf 'acceptance\t%s\n' 'A saved project displays the submitted name on its overview.'
	printf 'out_of_scope\t%s\n' 'Project deletion.'
	printf 'sensors\t%s\n' 'The project creation smoke test passes.'
	printf 'notes\t%s\n' 'Use the existing project fixture.'
} >"$TMP_DIR/sample.tsv"

sample_ids="$(cut -f1 "$TMP_DIR/sample.tsv")"
[ "$sample_ids" = "$expected_ids" ] || fail "sample submission does not cover every form field"
awk -F '\t' 'NF != 2 || $2 == "" { exit 1 }' "$TMP_DIR/sample.tsv" \
	|| fail "sample submission contains an empty answer"

printf 'feature issue form structure and sample submission passed\n'
