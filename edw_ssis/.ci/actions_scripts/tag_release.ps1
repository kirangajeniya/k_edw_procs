git checkout main
git pull

# Default output encoding set to UTF8
$PSDefaultParameterValues['Out-File:Encoding'] = 'utf8'

$current_tag = $(git for-each-ref --sort=-taggerdate --format '%(tag)' --count=1 refs/tags)
Write-Host "Most recent tag: $current_tag"

$timestamp = "{0:yyyyMMddHHmmss}" -f (get-date)

if ($current_tag.substring(0,3) -eq 'REL') {
  # Convert from old tag format if required
  $new_tag_base = "v{0:yyyy.MM.dd}" -f (get-date)
  $new_tag = "$($new_tag_base).0"

  git tag $new_tag -m "$new_tag $timestamp"
  git push origin $new_tag

} else {
  Write-Host "Create new tag"

  $current_tag_base = $current_tag.Substring(0,$current_tag.LastIndexOf('.'))
  $current_tag_counter = [int]::parse($current_tag.substring(1).split(".")[3])

  Write-Host "Most recent tag: $current_tag"
  Write-Host "Most recent tag base: $current_tag_base"
  Write-Host "Most recent tag counter: $current_tag_counter"

  $new_tag_base = "v{0:yyyy.MM.dd}" -f (get-date)
  $counter = 0
  if ($current_tag_base -eq $new_tag_base) {
                  $counter = $current_tag_counter + 1
  } elseif ($current_tag_week -ne $week) {
                  $counter = 0
  }

  Write-Host $counter

  $new_tag = "$($new_tag_base).$($counter)"
  Write-Host "Tag we are creating: $new_tag"

  "## $($new_tag)" | Out-File -Append .\.ci\release_notes\$($new_tag)_$($timestamp).md
  $diff_cmd = "git diff " +  $current_tag + ".. --name-only --diff-filter=d"
  $files = Invoke-Expression $diff_cmd

  Write-Host "Changed files:"
  $files
  $files | % { "- " + $_ | Out-File -Append .\.ci\release_notes\$($new_tag)_$($timestamp).md }
  git status
  git add .
  git commit -m "$($new_tag) - Updating release notes"
  git push

  git tag $new_tag -m "$new_tag $timestamp"
  git push origin $new_tag

  $current_tag = $(git for-each-ref --sort=-taggerdate --format '%(tag)' --count=1 refs/tags)
  Write-Host "Most recent tag: $current_tag"
}

#
