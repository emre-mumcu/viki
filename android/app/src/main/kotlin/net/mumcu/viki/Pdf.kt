package net.mumcu.viki

import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Typeface
import android.graphics.pdf.PdfDocument
import org.json.JSONArray
import java.io.ByteArrayOutputStream

/** Draws A4 pages from the simple commands that `report.dart` creates. */
object Pdf {
    fun draw(json: String): ByteArray {
        val pages = JSONArray(json)
        val pdf = PdfDocument()
        try {
            for (i in 0 until pages.length()) {
                val page = pdf.startPage(PdfDocument.PageInfo.Builder(595, 842, i + 1).create())
                val commands = pages.getJSONArray(i)
                for (j in 0 until commands.length()) command(page.canvas, commands.getJSONArray(j))
                pdf.finishPage(page)
            }
            return ByteArrayOutputStream().also(pdf::writeTo).toByteArray()
        } finally {
            pdf.close()
        }
    }

    private fun command(canvas: Canvas, a: JSONArray) {
        fun f(i: Int) = a.getDouble(i).toFloat()
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        when (a.getString(0)) {
            // text: x, baseline, size, colour, bold, alignment 0/1/2, string
            "t" -> {
                paint.textSize = f(3)
                paint.color = a.getLong(4).toInt()
                paint.typeface = Typeface.create(Typeface.SANS_SERIF, if (a.getBoolean(5)) Typeface.BOLD else Typeface.NORMAL)
                paint.textAlign = arrayOf(Paint.Align.LEFT, Paint.Align.CENTER, Paint.Align.RIGHT)[a.getInt(6)]
                canvas.drawText(a.getString(7), f(1), f(2), paint)
            }
            // rounded rectangle: left, top, right, bottom, radius, colour
            "r" -> {
                paint.color = a.getLong(6).toInt()
                canvas.drawRoundRect(f(1), f(2), f(3), f(4), f(5), f(5), paint)
            }
            // line through points: width, colour, x, y, x, y, ...
            "l" -> {
                paint.style = Paint.Style.STROKE
                paint.strokeJoin = Paint.Join.ROUND
                paint.strokeWidth = f(1)
                paint.color = a.getLong(2).toInt()
                val path = Path()
                for (i in 3 until a.length() step 2) {
                    if (i == 3) path.moveTo(f(i), f(i + 1)) else path.lineTo(f(i), f(i + 1))
                }
                canvas.drawPath(path, paint)
            }
        }
    }
}
