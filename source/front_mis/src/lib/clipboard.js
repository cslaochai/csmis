/**
 * 剪贴板复制 —— 全前端唯一实现
 *
 * 为什么要收口：复制是登录页「登录凭据」和后续列表页共用的动作，
 * 每个页面各写一份会导致失败路径不一致 —— 有的 catch 后提示「复制失败」，
 * 有的什么都不做（点了没反应，用户以为按钮坏了）。
 *
 * 为什么必须带降级：`navigator.clipboard` 只在**安全上下文**存在（https / localhost / 127.0.0.1）。
 * 本项目经常用 `http://192.168.x.x:3100` 访问开发机（非安全上下文）→ `navigator.clipboard`
 * 是 undefined 或直接 reject。只写 clipboard 的实现会在局域网访问下**恒失败**，
 * 而开发机上（localhost）测不出来。
 */

/**
 * 降级复制：临时 textarea + execCommand。
 * 不能用 display:none / visibility:hidden（不可选中，select() 无效），只能移出视口。
 * @param {string} text
 * @returns {boolean}
 */
function legacyCopy(text) {
  try {
    const ta = document.createElement('textarea')
    ta.value = text
    ta.setAttribute('readonly', '')
    ta.style.position = 'fixed'
    ta.style.top = '-1000px'
    ta.style.left = '-1000px'
    ta.style.opacity = '0'
    document.body.appendChild(ta)
    ta.select()
    ta.setSelectionRange(0, text.length)
    const ok = document.execCommand('copy')
    document.body.removeChild(ta)
    return ok
  } catch (e) {
    console.error('降级复制失败', e)
    return false
  }
}

/**
 * 复制文本到剪贴板
 *
 * @param {string|number|null|undefined} raw 待复制内容（雪花 ID 请传字符串）
 * @returns {Promise<boolean>} 是否复制成功 —— 调用方必须据此提示，不要不声不响
 */
export function copyText(raw) {
  const text = raw === null || raw === undefined ? '' : String(raw).trim()
  if (!text) return Promise.resolve(false)

  if (navigator.clipboard?.writeText) {
    // 有些环境下 clipboard 存在但仍会 reject（页面失焦、权限被拒）→ 一律回落到 execCommand
    return navigator.clipboard
      .writeText(text)
      .then(() => true)
      .catch(() => legacyCopy(text))
  }
  return Promise.resolve(legacyCopy(text))
}
