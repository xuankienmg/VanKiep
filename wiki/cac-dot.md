<script setup>
import waves from './data/waves.json'
</script>

# Các đợt

Một ván có **{{ waves.count }} đợt**. Đợt có boss được đánh dấu ★. Số lượng ghi ở đây là số gốc, chưa tính *yêu triều* (đánh dễ thì đợt sau đông hơn, thua thì bớt). Hệ số máu/công nhân vào chỉ số gốc của yêu. Nhóm ghi "(ra sau)" xuất hiện sau khi nhóm đầu đã ra hết.

Đợt 3–9 thay đổi theo đường bạn chọn ở ngã rẽ (trước đợt 3 và đợt 6); bảng dưới là đợt gốc.

<table>
  <thead><tr><th>Đợt</th><th>Yêu</th><th>Máu ×</th><th>Công ×</th></tr></thead>
  <tbody>
    <tr v-for="w in waves.list" :key="w.wave">
      <td style="white-space:nowrap"><b>{{ w.wave }}</b><span v-if="w.boss"> ★</span></td>
      <td><span v-for="g in w.groups" :key="g.type + g.phase" style="margin-right:10px">
        <b v-if="g.boss">{{ g.name }}</b><span v-else>{{ g.n }} {{ g.name }}</span><small v-if="g.phase"> (ra sau)</small>
      </span></td>
      <td>{{ String(w.hp_k).replace('.', ',') }}</td><td>{{ String(w.dmg_k).replace('.', ',') }}</td>
    </tr>
  </tbody>
</table>
