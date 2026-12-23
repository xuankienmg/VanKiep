import actives from '../../../data/actives.json'
import ults from '../../../data/ults.json'
import enemies from '../../../data/enemies.json'
import sects from '../../../data/sects.json'
import quality from '../../../data/quality.json'

export const schools = sects
export type Clip = { key:string, title:string, group:string, sect?:string, note?:string, image?:string, pair?:string }
export const clips: Clip[] = []
for (const a of actives) {
  const pair = a.id + '_hoa'
  clips.push({key:a.id, title:a.name, group:'Tuyệt kĩ', sect:a.sect, note:a.text, pair},
    {key:pair, title:a.hoa_name, group:'Hoá', sect:a.sect, note:a.hoa_text, pair:a.id})
}
for (const u of ults)
  clips.push({key:'ult-'+u.id, title:u.name, group:'Thần thông', sect:u.sect, note:u.desc})
for (const s of sects)
  clips.push({key:'atk-'+s.id, title:s.name, group:'Đòn thường', sect:s.id})
for (const e of enemies)
  clips.push({key:e.boss?e.id:'enemy-'+e.id, title:e.name, group:e.boss?'Boss':'Yêu thú', note:e.desc, image:'/img/enemies/'+e.id+'.png'})
clips.push(
  { key:'thi-boom', title:'Bạo Thi · Tự bạo', group:'Yêu thú', image:'/img/enemies/thi.png' },
  { key:'vu-heal', title:'Yêu Vu · Hồi phục', group:'Yêu thú', image:'/img/enemies/vu.png' },
  { key:'defeat', title:'Đệ tử bị hạ', group:'Giao chiến' },
)
for (const [key,title] of [['dial','Quay Bát Quái'],['eclipse','Nhật thực'],...quality.map(q=>['summon'+q.id,'Chiêu mộ · '+q.name]),['shop','Hào quang cổ vật'],['realm1','Đột phá · Trúc Cơ'],['realm2','Đột phá · Kết Đan']])
  clips.push({key:'ui-'+key,title,group:'Giao diện'})
