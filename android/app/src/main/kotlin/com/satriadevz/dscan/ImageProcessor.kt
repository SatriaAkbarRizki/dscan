package com.satriadevz.dscan

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.Paint
import androidx.exifinterface.media.ExifInterface
import java.io.File
import java.io.FileOutputStream
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

object ImageProcessor {
    fun process(
        sourcePath: String,
        outputPath: String,
        maxDimension: Int,
        jpegQuality: Int,
        corners: DoubleArray?,
        quarterTurns: Int
    ): Boolean {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(sourcePath, bounds)
        if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return false

        val targetDimension = max(1, maxDimension)
        val decodeOptions = BitmapFactory.Options().apply {
            inSampleSize = calculateInSampleSize(
                bounds.outWidth,
                bounds.outHeight,
                targetDimension
            )
            inPreferredConfig = Bitmap.Config.ARGB_8888
        }

        var decoded = BitmapFactory.decodeFile(sourcePath, decodeOptions) ?: return false
        var current = decoded
        try {
            val orientation = try {
                ExifInterface(sourcePath).getAttributeInt(
                    ExifInterface.TAG_ORIENTATION,
                    ExifInterface.ORIENTATION_NORMAL
                )
            } catch (_: Exception) {
                ExifInterface.ORIENTATION_NORMAL
            }

            val oriented = applyExifOrientation(current, orientation)
            if (oriented !== current) {
                current.recycle()
                current = oriented
            }

            val turns = ((quarterTurns % 4) + 4) % 4
            if (turns != 0) {
                val rotated = rotateBitmap(current, turns * 90)
                if (rotated !== current) {
                    current.recycle()
                    current = rotated
                }
            }

            val processed = if (corners != null && corners.size == 8) {
                rectify(current, corners, targetDimension)
            } else {
                scaleToMax(current, targetDimension)
            }
            if (processed !== current) {
                current.recycle()
                current = processed
            }

            val output = File(outputPath)
            output.parentFile?.mkdirs()
            FileOutputStream(output).use { stream ->
                current.compress(
                    Bitmap.CompressFormat.JPEG,
                    jpegQuality.coerceIn(1, 100),
                    stream
                )
            }
            return true
        } finally {
            if (!current.isRecycled) current.recycle()
        }
    }

    private fun calculateInSampleSize(
        width: Int,
        height: Int,
        maxDimension: Int
    ): Int {
        var sample = 1
        val longestSide = max(width, height)
        while (longestSide / (sample * 2) >= maxDimension) {
            sample *= 2
        }
        return sample
    }

    private fun applyExifOrientation(bitmap: Bitmap, orientation: Int): Bitmap {
        val matrix = Matrix()
        when (orientation) {
            ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> matrix.setScale(-1f, 1f)
            ExifInterface.ORIENTATION_ROTATE_180 -> matrix.setRotate(180f)
            ExifInterface.ORIENTATION_FLIP_VERTICAL -> matrix.setScale(1f, -1f)
            ExifInterface.ORIENTATION_TRANSPOSE -> {
                matrix.setRotate(90f)
                matrix.postScale(-1f, 1f)
            }
            ExifInterface.ORIENTATION_ROTATE_90 -> matrix.setRotate(90f)
            ExifInterface.ORIENTATION_TRANSVERSE -> {
                matrix.setRotate(270f)
                matrix.postScale(-1f, 1f)
            }
            ExifInterface.ORIENTATION_ROTATE_270 -> matrix.setRotate(270f)
            else -> return bitmap
        }
        return transformBitmap(bitmap, matrix)
    }

    private fun rotateBitmap(bitmap: Bitmap, degrees: Int): Bitmap {
        val normalized = ((degrees % 360) + 360) % 360
        if (normalized == 0) return bitmap
        val matrix = Matrix()
        matrix.setRotate(normalized.toFloat())
        return transformBitmap(bitmap, matrix)
    }

    private fun transformBitmap(bitmap: Bitmap, matrix: Matrix): Bitmap {
        return Bitmap.createBitmap(
            bitmap,
            0,
            0,
            bitmap.width,
            bitmap.height,
            matrix,
            true
        )
    }

    private fun scaleToMax(bitmap: Bitmap, maxDimension: Int): Bitmap {
        val longestSide = max(bitmap.width, bitmap.height)
        if (longestSide <= maxDimension) return bitmap

        val scale = maxDimension.toDouble() / longestSide
        val width = max(1, (bitmap.width * scale).roundToInt())
        val height = max(1, (bitmap.height * scale).roundToInt())
        return Bitmap.createScaledBitmap(bitmap, width, height, true)
    }

    private fun isFullFrame(corners: DoubleArray): Boolean {
        val target = doubleArrayOf(0.0, 0.0, 1.0, 0.0, 1.0, 1.0, 0.0, 1.0)
        for (i in corners.indices) {
            if (abs(corners[i] - target[i]) > 0.002) return false
        }
        return true
    }

    private fun rectify(
        bitmap: Bitmap,
        corners: DoubleArray,
        maxDimension: Int
    ): Bitmap {
        if (isFullFrame(corners)) return scaleToMax(bitmap, maxDimension)

        val maxX = max(0, bitmap.width - 1).toFloat()
        val maxY = max(0, bitmap.height - 1).toFloat()
        val points = FloatArray(8)
        for (i in 0 until 4) {
            points[i * 2] = (corners[i * 2].coerceIn(0.0, 1.0) * maxX).toFloat()
            points[i * 2 + 1] = (corners[i * 2 + 1].coerceIn(0.0, 1.0) * maxY).toFloat()
        }

        fun distance(x1: Float, y1: Float, x2: Float, y2: Float): Float {
            return hypot((x1 - x2).toDouble(), (y1 - y2).toDouble()).toFloat()
        }

        var outputWidth = max(
            1,
            ((distance(points[0], points[1], points[2], points[3]) +
                distance(points[6], points[7], points[4], points[5])) / 2f)
                .roundToInt()
        )
        var outputHeight = max(
            1,
            ((distance(points[0], points[1], points[6], points[7]) +
                distance(points[2], points[3], points[4], points[5])) / 2f)
                .roundToInt()
        )

        val longestSide = max(outputWidth, outputHeight)
        if (longestSide > maxDimension) {
            val scale = maxDimension.toFloat() / longestSide
            outputWidth = max(1, (outputWidth * scale).roundToInt())
            outputHeight = max(1, (outputHeight * scale).roundToInt())
        }

        val destination = floatArrayOf(
            0f,
            0f,
            outputWidth.toFloat(),
            0f,
            outputWidth.toFloat(),
            outputHeight.toFloat(),
            0f,
            outputHeight.toFloat()
        )
        val matrix = Matrix()
        if (!matrix.setPolyToPoly(points, 0, destination, 0, 4)) {
            return scaleToMax(bitmap, maxDimension)
        }

        val output = Bitmap.createBitmap(
            outputWidth,
            outputHeight,
            Bitmap.Config.ARGB_8888
        )
        val canvas = Canvas(output)
        canvas.drawColor(Color.WHITE)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
        canvas.clipRect(0f, 0f, outputWidth.toFloat(), outputHeight.toFloat())
        canvas.drawBitmap(bitmap, matrix, paint)
        return output
    }
}
