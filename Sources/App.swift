import SwiftUI
import UIKit
import UniformTypeIdentifiers
import CryptoKit
struct Bone: Codable { var hash:Int32; var offset:Int; var length:Int }
struct Resource: Codable { var name:String; var start:Int; var size:Int; var sizeField:Int; var bones:[Bone] }
struct Layout: Codable { var sha:String; var objects:[Resource] }
struct Change: Codable { var hash:Int32; var position:[Float]; var rotation:[Float]; var scale:[Float]; var name:String; var parent:Int32 }
struct Pack: Codable, Identifiable { var id=UUID(); var name:String; var targets:[String]; var changes:[Change]; var femaleChanges:[Change]? = nil; func changesFor(_ target:String)->[Change] { target == "BaseBoneFemale_Mesh" ? (femaleChanges ?? changes) : changes } }
let initial=Pack(name:"Cuello",targets:["BaseBoneMale_Mesh","BaseBoneFemale_Mesh"],changes:[Change(hash:-1197037021,position:[-0.305083,-0.003953743,-2e-6],rotation:[0,2.686321,-8e-6,-1.3e-5],scale:[1.5555551,1.5555551,1.5555551],name:"bone_Head",parent:-1541408846)],femaleChanges:[Change(hash:-1197037021,position:[-0.305083,-0.003953743,-2e-6],rotation:[0,2.686321,-8e-6,-1.3e-5],scale:[1.5,1.5,1.5],name:"bone_Head",parent:-1541408846)])
let pecho=Pack(name:"Pecho",targets:["BaseBoneMale_Mesh","BaseBoneFemale_Mesh"],changes:[Change(hash:-1197037021,position:[-0.086620286,0,0],rotation:[-0.0,-3.1463483e-7,0.11343982,0.9935449],scale:[1.5555556,1.5555556,1.5555556],name:"bone_Head",parent:1892485702)],femaleChanges:[Change(hash:-1197037021,position:[-0.086620286,0,0],rotation:[-0.0,-3.1463483e-7,0.11343982,0.9935449],scale:[1.5,1.5,1.5],name:"bone_Head",parent:1892485702)])
let head=Pack(name:"Head",targets:["BaseBoneMale_Mesh","BaseBoneFemale_Mesh"],changes:[Change(hash:-1197037021,position:[-0.3850825,-0.07463853,-2.822106e-7],rotation:[0,0.6863212,3.6239078e-6,9.350973e-7],scale:[1.5555556,1.5555556,1.5555556],name:"bone_Head",parent:-1541408846)],femaleChanges:[Change(hash:-1197037021,position:[-0.3850825,-0.07463853,-2.822106e-7],rotation:[0,0.6863212,3.6239078e-6,9.350973e-7],scale:[1.5,1.5,1.5],name:"bone_Head",parent:-1541408846)])
let sintura=Pack(name:"Sintura",targets:["BaseBoneMale_Mesh","BaseBoneFemale_Mesh"],changes:[Change(hash:-1197037021,position:[-0.0,0,0],rotation:[0,0.6863212,3.6239078e-6,9.350973e-7],scale:[1.5555556,1.5555556,1.5555556],name:"bone_Head",parent:-1541408846)],femaleChanges:[Change(hash:-1197037021,position:[-0.0,0,0],rotation:[0,0.6863212,3.6239078e-6,9.350973e-7],scale:[1.5,1.5,1.5],name:"bone_Head",parent:-1541408846)])
struct Failure: LocalizedError { var message:String; var errorDescription:String? { message } }
func le(_ n:UInt32)->Data { var x=n.littleEndian; return withUnsafeBytes(of:&x){Data($0)} }
func edit(_ input:Data,_ packs:[Pack]) throws -> Data {
 let layout=try JSONDecoder().decode(Layout.self,from:Data(contentsOf:Bundle.main.url(forResource:"layout",withExtension:"json")!))
 guard SHA256.hash(data:input).map({String(format:"%02x",$0)}).joined()==layout.sha else {throw Failure(message:"Archivo distinto del original compatible")}
 guard !packs.isEmpty else {throw Failure(message:"Selecciona packs")}
 var result=input
 for pack in packs { guard !pack.targets.isEmpty, Set(pack.targets).isSubset(of:Set(layout.objects.map{$0.name})), !pack.changes.isEmpty else {throw Failure(message:"Pack inválido")}}
 for obj in layout.objects {
  var body=Data(input[(128+obj.start)..<(128+obj.start+obj.size)]); var edits:[(Bone,Data)]=[]; var seen=Set<Int32>()
  for pack in packs where pack.targets.contains(obj.name) { for c in pack.changesFor(obj.name) {
   guard seen.insert(c.hash).inserted, let bone=obj.bones.first(where:{$0.hash==c.hash}), c.position.count==3,c.rotation.count==4,c.scale.count==3, (c.position+c.rotation+c.scale).allSatisfy({$0.isFinite}), !c.name.isEmpty,c.name.utf8.count<=256 else {throw Failure(message:"Código inválido, desconocido o en conflicto: \(c.hash)")}
   var bytes=Data(); for f in c.position+c.rotation+c.scale {bytes.append(le(f.bitPattern))}; let name=Data(c.name.utf8); bytes.append(le(UInt32(name.count)));bytes.append(name);bytes.append(Data(repeating:0,count:(4-name.count%4)%4));bytes.append(le(UInt32(bitPattern:c.hash)));bytes.append(le(UInt32(bitPattern:c.parent)));edits.append((bone,bytes))
  }}
  for (bone,bytes) in edits.sorted(by:{$0.0.offset>$1.0.offset}) {body.replaceSubrange(bone.offset..<bone.offset+bone.length,with:bytes)}
  guard body.count<=obj.size else {throw Failure(message:"El pack supera el espacio disponible")}
  let size=body.count;body.append(Data(repeating:0,count:obj.size-size));result.replaceSubrange(128+obj.start..<128+obj.start+obj.size,with:body);result.replaceSubrange(128+obj.sizeField..<128+obj.sizeField+4,with:le(UInt32(size)))
 }
 return result
}
struct Output: FileDocument { static var readableContentTypes:[UTType]{[.data]}; var data:Data; init(data:Data){self.data=data};init(configuration:ReadConfiguration)throws{data=configuration.file.regularFileContents ?? Data()};func fileWrapper(configuration:WriteConfiguration)throws->FileWrapper{FileWrapper(regularFileWithContents:data)} }
@main struct PantherApp: App { var body:some Scene {WindowGroup{MainView().preferredColorScheme(.dark)}} }
struct MainView: View {
 @State private var packs:[Pack]=(try? JSONDecoder().decode([Pack].self,from:UserDefaults.standard.data(forKey:"packs") ?? Data())) ?? [head,initial,pecho,sintura]
 @State private var selected=Set<UUID>()
 @State private var source:Data?
 @State private var filename="assetindexer"
 @State private var holograma=false
 @State private var importing=false
 @State private var loading=false
 @State private var exporting=false
 @State private var sharing=false
 @State private var shareURL:URL?
 @State private var output:Output?
 @State private var message=""
 private let accent=Color(red:1,green:0.14,blue:0.30)
 private let panel=Color(red:0.11,green:0.06,blue:0.08)
 func tile<V:View>(@ViewBuilder content:()->V)->some View {
  content().padding(16).frame(maxWidth:.infinity,alignment:.leading).background(panel,in:RoundedRectangle(cornerRadius:16)).overlay(RoundedRectangle(cornerRadius:16).strokeBorder(accent.opacity(0.3),lineWidth:1))
 }
 var body:some View {
  ScrollView {
   VStack(spacing:18) {
    ZStack {
     Circle().stroke(accent.opacity(0.18),lineWidth:1).frame(width:116,height:116)
     Circle().stroke(accent.opacity(0.7),style:StrokeStyle(lineWidth:1,dash:[12,5])).frame(width:94,height:94)
     Image(systemName:"cpu").font(.system(size:46,weight:.light)).foregroundStyle(accent).shadow(color:accent.opacity(0.8),radius:12)
    }.padding(.top,16)
    VStack(spacing:6){Text("ASSET EDITOR").font(.system(size:30,weight:.black,design:.monospaced)).foregroundStyle(accent);Text("C Y B E R  R E D").font(.caption.weight(.semibold)).foregroundStyle(.secondary)}
    Button { holograma=true } label: { tile { Label("HOLOGRAMA",systemImage:"paintpalette").foregroundStyle(accent) } }.buttonStyle(.plain)
    Button { importing=true; message="Selecciona un archivo" } label: {tile {HStack(spacing:14){Image(systemName:"folder.open").font(.title2).foregroundStyle(accent);VStack(alignment:.leading,spacing:5){Text("Importar archivo").font(.headline);Text(loading ? "Importando…" : (source == nil ? "assetindexer" : filename)).font(.caption).foregroundStyle(.secondary).lineLimit(1)};Spacer();Image(systemName:"chevron.right").foregroundStyle(accent)}}}.buttonStyle(.plain)
    if loading { ProgressView("Importando archivo…") }; if !message.isEmpty { Text(message).font(.footnote).foregroundStyle(.secondary) }
    HStack{Text("PACKS PREMIUM").font(.caption.weight(.bold)).foregroundStyle(accent);Spacer();Text("\(packs.count) DISPONIBLES").font(.caption2).foregroundStyle(.secondary)}
    ForEach(packs){p in tile {Toggle(isOn:Binding(get:{selected.contains(p.id)},set:{v in if v {selected.insert(p.id)}else{selected.remove(p.id)};output=nil})){HStack(spacing:12){Image(systemName:"bolt.fill").foregroundStyle(accent);Text(p.name).font(.headline)}}.tint(accent)}}
    HStack{Text("Seleccionados").foregroundStyle(.secondary);Spacer();Text("\(selected.count)").font(.title2.monospacedDigit().bold()).foregroundStyle(accent)}.padding(.horizontal,4)
    Button {do{guard let source else{throw Failure(message:"Selecciona un archivo")};output=Output(data:try edit(source,packs.filter{selected.contains($0.id)}));message="Archivo preparado para exportar"}catch{output=nil;message=error.localizedDescription}} label:{Label("APLICAR PACKS",systemImage:"bolt.fill").font(.headline).frame(maxWidth:.infinity).padding(17).background(accent,in:RoundedRectangle(cornerRadius:12)).foregroundStyle(.black)}.disabled(source==nil || selected.isEmpty).opacity(source==nil || selected.isEmpty ? 0.45:1)
    Button {exporting=true} label:{Label("EXPORTAR ARCHIVO",systemImage:"square.and.arrow.up").font(.headline).frame(maxWidth:.infinity).padding(15).foregroundStyle(accent).overlay(RoundedRectangle(cornerRadius:12).strokeBorder(accent,lineWidth:1))}.disabled(output==nil).opacity(output==nil ? 0.45:1)

    Button {
     do {
      guard let output else { return }
      let folder=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString,isDirectory:true)
      try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
      let url=folder.appendingPathComponent(filename)
      try output.data.write(to:url,options:.atomic)
      shareURL=url; sharing=true
     } catch { message="Error al compartir: "+error.localizedDescription }
    } label: { Label("COMPARTIR ARCHIVO",systemImage:"square.and.arrow.up").font(.headline).frame(maxWidth:.infinity).padding(15).foregroundStyle(accent).overlay(RoundedRectangle(cornerRadius:12).strokeBorder(accent,lineWidth:1)) }.disabled(output==nil).opacity(output==nil ? 0.45:1)
    Text("CYBER RED  /  V1.0").font(.caption2.monospaced()).foregroundStyle(.secondary).padding(.top,8)
   }.padding(20)
  }.onAppear { if let index = packs.firstIndex(where:{$0.name == "Head"}) { let item = packs.remove(at:index); packs.insert(item,at:0) } else { packs.insert(head,at:0) }; if !packs.contains(where:{$0.name == "Pecho"}) { packs.append(pecho) }; if let index = packs.firstIndex(where:{$0.name == "Sintura"}) { let item = packs.remove(at:index); packs.append(item) } else { packs.append(sintura) }; for i in packs.indices where packs[i].name == "Pack 01" || packs[i].name == "Cuello" { packs[i].name = "Cuello"; packs[i].changes = initial.changes; packs[i].femaleChanges = initial.femaleChanges }; if let data = try? JSONEncoder().encode(packs) { UserDefaults.standard.set(data, forKey: "packs") } }.background(Color(red:0.035,green:0.025,blue:0.03).ignoresSafeArea()).tint(accent)
  .sheet(isPresented:$holograma) { HologramaView() }
  .sheet(isPresented:$importing) {
   ImportPicker { url in
    importing=false
    guard let url else { message="Importación cancelada"; return }
    loading=true; source=nil; output=nil; message="Importando archivo…"
    DispatchQueue.global(qos:.userInitiated).async {
     let access=url.startAccessingSecurityScopedResource()
     defer { if access { url.stopAccessingSecurityScopedResource() } }
     do {
      let data=try Data(contentsOf:url)
      guard !data.isEmpty else { throw Failure(message:"El archivo está vacío") }
      DispatchQueue.main.async { source=data; filename=url.lastPathComponent; loading=false; message="Archivo cargado: "+ByteCountFormatter.string(fromByteCount:Int64(data.count),countStyle:.file) }
     } catch {
      DispatchQueue.main.async { loading=false; message="Error de lectura: "+error.localizedDescription }
     }
    }
   }
  }
  .sheet(isPresented:$sharing,onDismiss:{ if let url=shareURL { try? FileManager.default.removeItem(at:url.deletingLastPathComponent()) }; shareURL=nil }) {
   if let url=shareURL { ShareSheet(url:url) }
  }
  .fileExporter(isPresented:$exporting,document:output,contentType:.data,defaultFilename:filename){r in switch r{case .success:message="Copia guardada";case .failure(let e):message=e.localizedDescription}}
 }
}

struct ImportPicker: UIViewControllerRepresentable {
 var completion: (URL?) -> Void
 func makeCoordinator() -> Coordinator { Coordinator(completion) }
 func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
  let picker=UIDocumentPickerViewController(forOpeningContentTypes:[.item],asCopy:true)
  picker.allowsMultipleSelection=false
  picker.delegate=context.coordinator
  return picker
 }
 func updateUIViewController(_ controller: UIDocumentPickerViewController, context: Context) {}
 final class Coordinator: NSObject, UIDocumentPickerDelegate {
  let completion:(URL?) -> Void
  init(_ completion:@escaping (URL?) -> Void) { self.completion=completion }
  func documentPicker(_ controller:UIDocumentPickerViewController,didPickDocumentsAt urls:[URL]) { completion(urls.first) }
  func documentPickerWasCancelled(_ controller:UIDocumentPickerViewController) { completion(nil) }
 }
}

struct ShareSheet: UIViewControllerRepresentable {
 let url:URL
 func makeUIViewController(context:Context)->UIActivityViewController {
  UIActivityViewController(activityItems:[url],applicationActivities:nil)
 }
 func updateUIViewController(_ controller:UIActivityViewController,context:Context) {}
}

struct HologramaView: View {
 @Environment(\.dismiss) private var dismiss
 @State private var rgba:[Double]=[0.88888,1,1,1]
 @State private var importing=false
 @State private var filename=""
 @State private var message=""
 @State private var source:Data?
 private let accent=Color(red:1,green:0.14,blue:0.30)
 var values:[String] { rgba.map { String(format:"%.5f",$0) } }
 var integers:[String] { rgba.map { String(Int(($0*255).rounded())) } }
 var codes:[String] {
  ["float4("+values.joined(separator:", ")+")",
   "_Color (\"Color\", Color) = ("+values.joined(separator:", ")+")",
   "new Color("+values.map{$0+"f"}.joined(separator:", ")+")",
   "new Color32("+integers.joined(separator:", ")+")"]
 }
 var body:some View {
  NavigationView {
   ScrollView {
    VStack(alignment:.leading,spacing:16) {
     Button { importing=true } label: { Label(filename.isEmpty ? "Importar shaders" : filename,systemImage:"folder.open") }
     if !message.isEmpty { Text(message).font(.caption) }
     RoundedRectangle(cornerRadius:12).fill(Color(red:rgba[0],green:rgba[1],blue:rgba[2],opacity:rgba[3])).frame(height:120).background(Color.gray.opacity(0.3))
     HStack {
      Button("Cian"){rgba=[0.88888,1,1,1]}
      Button("Rojo"){rgba=[1,0,0,1]}
      Button("Blanco"){rgba=[1,1,1,1]}
     }.buttonStyle(.bordered)
     ForEach(0..<4,id:\.self) { i in
      VStack(alignment:.leading) {
       HStack { Text(["R","G","B","A"][i]).bold(); Spacer(); Text(integers[i]); Text(values[i]).monospacedDigit() }
       Slider(value:$rgba[i],in:0...1,step:0.00001)
      }
     }
     Text("CÓDIGOS UNITY").font(.headline)
     ForEach(codes,id:\.self) { code in
      HStack { Text(code).font(.system(.caption,design:.monospaced)).textSelection(.enabled); Spacer(); Button { UIPasteboard.general.string=code; message="Código copiado" } label:{ Image(systemName:"doc.on.doc") } }
     }
     Text("Reemplazar códigos").font(.headline)
     Text("Pendiente de configurar la propiedad del shader. El archivo original no se modifica.").font(.caption).foregroundStyle(.secondary)
    }.padding()
   }.navigationTitle("Holograma").toolbar { ToolbarItem(placement:.confirmationAction) { Button("Cerrar"){dismiss()} } }
  }.tint(accent).preferredColorScheme(.dark)
  .sheet(isPresented:$importing) {
   ImportPicker { url in
    importing=false
    guard let url else { return }
    message="Importando…"
    DispatchQueue.global(qos:.userInitiated).async {
     let access=url.startAccessingSecurityScopedResource()
     defer { if access { url.stopAccessingSecurityScopedResource() } }
     do {
      let data=try Data(contentsOf:url)
      guard data.starts(with:Data("UnityFS".utf8)) else { throw Failure(message:"No es un archivo UnityFS") }
      DispatchQueue.main.async { source=data; filename=url.lastPathComponent; message="Archivo cargado: "+ByteCountFormatter.string(fromByteCount:Int64(data.count),countStyle:.file) }
     } catch { DispatchQueue.main.async { message=error.localizedDescription } }
    }
   }
  }
 }
}
