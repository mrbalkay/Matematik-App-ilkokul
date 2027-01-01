package net.balkay.matematik

import java.time.ZoneId
import java.time.ZonedDateTime
import org.json.JSONArray
import org.junit.Assert.assertEquals
import org.junit.Test

class HatirlatmaAlicisiTest {
    private val simdi = ZonedDateTime.of(2027, 1, 5, 23, 30, 0, 0, ZoneId.of("Europe/Istanbul"))

    private fun kalan(liste: String) = JSONArray(HatirlatmaAlicisi.gelecektekiler(liste, simdi)).let { l -> (0 until l.length()).map { l.getJSONObject(it).getInt("id") } }

    @Test
    fun telefonKapaliykenGecenlerElenir() {
        val l = """[
            {"id":1,"scheduledDateTime":"2027-01-05T10:00:00","timeZoneName":"Europe/Istanbul"},
            {"id":2,"scheduledDateTime":"2027-01-06T10:00:00","timeZoneName":"Europe/Istanbul","title":"Günaydın"},
            {"id":3,"scheduledDateTime":"2027-01-05T21:00:00","timeZoneName":"UTC"},
            {"id":4,"scheduledDateTime":"2027-01-05T20:00:00","timeZoneName":"UTC"}]"""
        assertEquals(listOf(2, 3), kalan(l))
    }

    @Test
    fun okunamayanKayitDurur() {
        assertEquals(listOf(5, 6), kalan("""[{"id":5},{"id":6,"scheduledDateTime":"yarın","timeZoneName":"Europe/Istanbul"}]"""))
        assertEquals("bozuk", HatirlatmaAlicisi.gelecektekiler("bozuk", simdi))
    }
}
