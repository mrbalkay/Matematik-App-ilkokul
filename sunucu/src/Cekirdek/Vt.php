<?php
declare(strict_types=1);

namespace Matematik\Cekirdek;

use PDO;
use PDOStatement;

/** Veritabanı (PDO MySQL / MariaDB). Bütün tarih-saatler UTC'dir; "gun" sütunları Türkiye günüdür. */
final class Vt
{
    private static ?PDO $pdo = null;

    public static function pdo(): PDO
    {
        if (self::$pdo === null) {
            self::$pdo = self::baglan([
                'sunucu' => Ayar::metin('vt.sunucu'),
                'port' => (int) Ayar::al('vt.port', 3306),
                'ad' => Ayar::metin('vt.ad'),
                'kullanici' => Ayar::metin('vt.kullanici'),
                'sifre' => Ayar::metin('vt.sifre'),
            ]);
        }
        return self::$pdo;
    }

    /** @param array{sunucu:string,port:int,ad:string,kullanici:string,sifre:string} $a */
    public static function baglan(array $a): PDO
    {
        $pdo = new PDO(
            sprintf('mysql:host=%s;port=%d;dbname=%s;charset=utf8mb4', $a['sunucu'], $a['port'], $a['ad']),
            $a['kullanici'],
            $a['sifre'],
            [
                PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
                PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
                PDO::ATTR_EMULATE_PREPARES => false,
                PDO::ATTR_TIMEOUT => 5,
            ]
        );
        $pdo->exec("SET time_zone = '+00:00', sql_mode = 'STRICT_ALL_TABLES,NO_ENGINE_SUBSTITUTION,ONLY_FULL_GROUP_BY'");
        return $pdo;
    }

    public static function kapat(): void
    {
        self::$pdo = null;
    }

    /** @param array<int|string,mixed> $p */
    public static function calistir(string $sql, array $p = []): PDOStatement
    {
        $s = self::pdo()->prepare($sql);
        $s->execute($p);
        return $s;
    }

    /** @param array<int|string,mixed> $p @return array<string,mixed>|null */
    public static function satir(string $sql, array $p = []): ?array
    {
        $r = self::calistir($sql, $p)->fetch();
        return $r === false ? null : $r;
    }

    /** @param array<int|string,mixed> $p @return list<array<string,mixed>> */
    public static function hepsi(string $sql, array $p = []): array
    {
        return self::calistir($sql, $p)->fetchAll();
    }

    /** @param array<int|string,mixed> $p */
    public static function deger(string $sql, array $p = []): mixed
    {
        $v = self::calistir($sql, $p)->fetchColumn();
        return $v === false ? null : $v;
    }

    /** @param array<string,mixed> $satir */
    public static function ekle(string $tablo, array $satir): int
    {
        $s = array_keys($satir);
        self::calistir(
            sprintf('INSERT INTO %s (%s) VALUES (%s)', $tablo, implode(', ', $s), implode(', ', array_fill(0, count($s), '?'))),
            array_values($satir)
        );
        return (int) self::pdo()->lastInsertId();
    }

    /**
     * İşlem (transaction). Kilit çakışmasında (1213, 1205) baştan en çok üç kez denenir; $is yan etkisiz olmalı.
     * @template T @param callable():T $is @return T
     */
    public static function islem(callable $is): mixed
    {
        for ($deneme = 1; ; $deneme++) {
            $pdo = self::pdo();
            $pdo->beginTransaction();
            try {
                $sonuc = $is();
                $pdo->commit();
                return $sonuc;
            } catch (\Throwable $e) {
                if ($pdo->inTransaction()) {
                    $pdo->rollBack();
                }
                $kod = $e instanceof \PDOException ? (int) ($e->errorInfo[1] ?? 0) : 0;
                if ($deneme >= 3 || !in_array($kod, [1213, 1205], true)) {
                    throw $e;
                }
                usleep(random_int(5, 40) * 1000);
            }
        }
    }

    /** Benzersizlik hatası mı (1062) */
    public static function tekrarMi(\PDOException $e): bool
    {
        return (int) ($e->errorInfo[1] ?? 0) === 1062;
    }
}
