<?php
declare(strict_types=1);

namespace Matematik\Panel\Sayfalar;

use Matematik\Cekirdek\Zaman;
use Matematik\Panel\Donem;
use Matematik\Panel\Form;
use Matematik\Panel\Gorunum;
use Matematik\Panel\Liste;
use Matematik\Panel\Panel;

final class Acilislar
{
    public static function goster(): void
    {
        $d = new Donem(7);
        $platform = Panel::suz('platform', ['android', 'ios', 'web']);
        $uye = Panel::suz('uye', ['0', '1']);
        $kaynak = Panel::suz('kaynak', ['simge', 'bildirim']);
        $l = new Liste('/acilislar', $d->parametre() + ['platform' => $platform, 'uye' => $uye, 'kaynak' => $kaynak]);
        $l->kosul('o.liste = 1 AND o.zaman >= ? AND o.zaman < ?', $d->anlar());
        foreach (['platform' => $platform, 'uye' => $uye, 'deger' => $kaynak] as $s => $v) {
            if ($v !== '') {
                $l->kosul("o.$s = ?", [$v]);
            }
        }
        $sec = 'o.zaman, o.kurulum_id, o.uye, o.uye_id, o.platform, o.surum, o.deger, k.uuid, k.isletim, k.model_turu';
        $bag = 'LEFT JOIN kurulumlar k ON k.id = o.kurulum_id';
        $k = static fn (?string $x): string => $x === 'bildirim' ? 'Bildirim' : 'Simge';
        if (Liste::csvMi()) {
            $l->csv('acilislar', $sec, 'olaylar o', $bag, 'o.zaman DESC', ['Zaman', 'Kurulum', 'Platform', 'İşletim sistemi', 'Cihaz türü', 'Sürüm', 'Üyelik', 'Kaynak'], static fn (array $r): array => [
                Zaman::goster($r['zaman'], 'd.m.Y H:i:s'), $r['uuid'] === null ? '' : strtoupper(bin2hex(substr($r['uuid'], 0, 3))), Gorunum::platform($r['platform']), $r['isletim'], $r['model_turu'], $r['surum'], $r['uye'] ? 'Üye' : 'Üyesiz', $k($r['deger']),
            ]);
        }
        $h = Liste::suzgec('/acilislar', $d, [
            Form::secim('Platform', 'platform', ['' => 'Hepsi', 'android' => 'Android', 'ios' => 'iOS', 'web' => 'Web'], $platform),
            Form::secim('Üyelik', 'uye', ['' => 'Hepsi', '1' => 'Üye', '0' => 'Üyesiz'], $uye),
            Form::secim('Kaynak', 'kaynak', ['' => 'Hepsi', 'simge' => 'Simge', 'bildirim' => 'Bildirim'], $kaynak),
        ]) . $l->html($sec, 'olaylar o', $bag, 'o.zaman DESC', ['Zaman', 'Kurulum', 'Cihaz', 'Sürüm', 'Üyelik', 'Kaynak'], static fn (array $r): array => [
            Zaman::goster($r['zaman']), Gorunum::kurulum($r['kurulum_id'], $r['uuid']), Gorunum::cihaz($r),
            Gorunum::e($r['surum']), Gorunum::uyelik($r['uye'], $r['uye_id']), $k($r['deger']),
        ], 'Bu süzgeçle açılış kaydı yok. Uygulama internete bağlanınca açılışlarını buraya gönderir.');
        Gorunum::sayfa('acilislar', 'Açılışlar', $h, $d->sekmeler('/acilislar', array_filter(['platform' => $platform, 'uye' => $uye, 'kaynak' => $kaynak], 'strlen')));
    }
}
