param(
  [Parameter(Mandatory=$true)]
  [string]$TargetFolder
)

if (-not (Test-Path -LiteralPath $TargetFolder)) {
  throw "TargetFolder not found: $TargetFolder"
}

# 파일명(키워드) 기반 분류 규칙
$CategoryRules = @{
  "문서" = @("보고", "문서", "서류", "회의록", "기안", "계획", "안내", "가이드", "매뉴얼", "양식", "계약", "proposal", "report", "doc")
  "금융" = @("영수증", "세금", "카드", "거래", "청구", "입금", "출금", "정산", "급여", "보험", "은행", "invoice", "receipt")
  "업무" = @("업무", "프로젝트", "요청", "진행", "업로드", "발주", "견적", "미팅", "클라이언트", "client", "project", "meeting")
  "학습" = @("강의", "수업", "과제", "시험", "정리", "공부", "note", "lecture", "study")
  "미디어" = @("사진", "영상", "동영상", "image", "video", "movie", "screenshot", "캡처")
  "개인" = @("개인", "가족", "여행", "취미", "health", "병원", "예약", "일기")
}

function Get-CategoryFromName([string]$name) {
  foreach ($cat in $CategoryRules.Keys) {
    foreach ($kw in $CategoryRules[$cat]) {
      if ($name.ToLower().Contains($kw.ToLower())) { return $cat }
    }
  }
  return "기타"
}

function Ensure-Folder([string]$path) {
  if (-not (Test-Path -LiteralPath $path)) {
    New-Item -ItemType Directory -Path $path | Out-Null
  }
}

function Move-WithDedup([string]$src, [string]$dstFolder) {
  $base = [System.IO.Path]::GetFileNameWithoutExtension($src)
  $ext  = [System.IO.Path]::GetExtension($src)
  $dst  = Join-Path $dstFolder ([System.IO.Path]::GetFileName($src))

  if (-not (Test-Path -LiteralPath $dst)) {
    Move-Item -LiteralPath $src -Destination $dst
    return
  }

  $i = 1
  while ($true) {
    $candidate = Join-Path $dstFolder ("{0} ({1}){2}" -f $base, $i, $ext)
    if (-not (Test-Path -LiteralPath $candidate)) {
      Move-Item -LiteralPath $src -Destination $candidate
      return
    }
    $i++
  }
}

# 실행
$targetFull = (Resolve-Path -LiteralPath $TargetFolder).Path

# 분류 폴더 생성
$allCats = $CategoryRules.Keys + @("기타") | Select-Object -Unique
foreach ($cat in $allCats) {
  Ensure-Folder (Join-Path $targetFull $cat)
}

# 대상 폴더의 파일만 이동 (하위 폴더는 유지)
Get-ChildItem -LiteralPath $targetFull -File | ForEach-Object {
  $cat = Get-CategoryFromName $_.Name
  $dest = Join-Path $targetFull $cat
  Move-WithDedup $_.FullName $dest
}

"Done. Organized files in: $targetFull"
