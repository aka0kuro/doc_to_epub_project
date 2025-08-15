# 🔄 Convertidor Multi-Formato a EPUB

**Motor de conversión robusto y eficiente** para transformar documentos de Microsoft Word, TXT, CHM, HTML y RTF al formato EPUB.

## ✨ Características del Motor

- **🔄 Conversión Multi-Formato**: DOC, DOCX, TXT, CHM, HTML, RTF → EPUB
- **⚡ Conversión por Lotes**: Procesa múltiples archivos simultáneamente
- **🎯 Metadatos Personalizables**: Título, autor y configuración avanzada
- **🛡️ Manejo Robusto de Errores**: Sistema de fallback en múltiples niveles
- **📊 Logging Detallado**: Seguimiento completo de todas las operaciones
- **🐍 Python Nativo**: Sin dependencias externas complejas

## 🚀 Instalación Rápida

### 1. Clonar el Repositorio
```bash
git clone <repositorio-doc-to-epub>
cd doc-to-epub
```

### 2. Instalar Dependencias del Sistema
```bash
sudo bash install.sh
```

### 3. Verificar Instalación
```bash
python3 doc_to_epub.py --help
```

## 📋 Requisitos del Sistema

- **Sistema Operativo**: Linux (Ubuntu, Debian, Arch, Fedora, Garuda)
- **Python**: 3.8 o superior
- **Dependencias Principales**: pandoc
- **Dependencias Opcionales**: calibre, extract_chmLib, antiword

## 🛠️ Funcionamiento Técnico

### 🔍 **Detección Automática de Formatos**

El sistema detecta automáticamente el formato de entrada basándose en la extensión del archivo:

```python
supported_formats = {
    '.doc': 'doc',      # Microsoft Word (legacy)
    '.docx': 'docx',    # Microsoft Word (moderno)
    '.txt': 'markdown', # Texto plano
    '.md': 'markdown',  # Markdown
    '.html': 'html',    # Páginas web
    '.htm': 'html',     # Páginas web (corta)
    '.rtf': 'rtf',      # Rich Text Format
    '.chm': 'chm'       # Microsoft Compiled HTML
}
```

### 🔄 **Flujo de Conversión Inteligente**

```
1. 📥 Entrada → 2. 🔍 Detección → 3. 🛠️ Pre-procesado → 4. 📚 Conversión → 5. 📤 Salida
   Archivo         Formato           Limpieza/Parseo    Pandoc → EPUB    Archivo EPUB
```

### 🛠️ **Pre-procesamiento por Formato**

#### **TXT → Markdown**
```python
def convert_txt_to_markdown(self, txt_file):
    # Detecta estructura automáticamente:
    # - Títulos (líneas que terminan con ':')
    # - Capítulos (líneas que empiezan con 'Capítulo')
    # - Listas (líneas que empiezan con '-', '*', números)
    # - Párrafos (líneas de texto normal)
```

#### **CHM → HTML**
```python
def convert_chm_to_html(self, chm_file):
    # 1. Extrae archivos CHM usando extract_chmLib
    # 2. Encuentra el archivo principal (index.html)
    # 3. Limpia y optimiza el HTML
    # 4. Prepara para conversión a EPUB
```

#### **RTF → HTML**
```python
def convert_rtf_to_html(self, rtf_file):
    # 1. Convierte RTF a HTML usando antiword
    # 2. Limpia el HTML generado
    # 3. Optimiza para conversión a EPUB
```

### 🎯 **Conversión Final con Pandoc**

```python
def convert_to_epub(self, input_file, title=None, author=None):
    # Construye comando pandoc con:
    # - Formato de entrada detectado
    # - Metadatos personalizados
    # - Opciones de optimización
    # - Salida en formato EPUB
```

## 📖 Uso del Motor

### 💻 **Línea de Comandos Básica**

```bash
# Conversión simple
python3 doc_to_epub.py documento.docx

# Conversión con metadatos
python3 doc_to_epub.py -t "Mi Libro" -a "Mi Autor" documento.docx

# Conversión por lotes
python3 doc_to_epub.py -d /ruta/a/documentos

# Conversión con opciones avanzadas
python3 doc_to_epub.py -t "Título" -a "Autor" -o "/salida" documento.docx
```

### 🔧 **Opciones Disponibles**

| Opción | Descripción | Ejemplo |
|--------|-------------|---------|
| `-t, --title` | Título del libro | `-t "Mi Novela"` |
| `-a, --author` | Autor del libro | `-a "Juan Pérez"` |
| `-o, --output` | Directorio de salida | `-o "/home/user/epubs"` |
| `-d, --directory` | Procesar directorio completo | `-d "/documentos"` |
| `-v, --verbose` | Modo verboso | `-v` |
| `-h, --help` | Mostrar ayuda | `-h` |

### 🐍 **Uso como Módulo Python**

```python
from doc_to_epub import MultiFormatToEpubConverter

# Crear instancia del convertidor
converter = MultiFormatToEpubConverter()

# Convertir archivo individual
converter.convert_to_epub("documento.docx", "Mi Libro", "Mi Autor")

# Conversión por lotes
converter.batch_convert("/ruta/documentos", "Título", "Autor")
```

## 🔧 Herramientas y Dependencias

### ✅ **Dependencias Principales (Requeridas)**

| Herramienta | Propósito | Instalación |
|-------------|-----------|-------------|
| **pandoc** | Conversión principal a EPUB | `sudo apt install pandoc` |

### ⚠️ **Dependencias Opcionales (Mejoran la Calidad)**

| Herramienta | Propósito | Instalación |
|-------------|-----------|-------------|
| **calibre** | Optimización de EPUB | `sudo apt install calibre` |
| **extract_chmLib** | Archivos CHM | `sudo apt install libchm-bin` |
| **antiword** | Archivos RTF | `sudo apt install antiword` |

### 🐍 **Dependencias Python**

```bash
pip3 install --user chardet python-magic beautifulsoup4 lxml
```

## 🐛 Solución de Problemas

### ❌ **Error: "pandoc no está instalado"**
```bash
# Ubuntu/Debian
sudo apt update && sudo apt install pandoc

# Arch/Garuda
sudo pacman -S pandoc

# Fedora
sudo dnf install pandoc
```

### ⚠️ **Advertencias sobre herramientas opcionales**
- **calibre**: Mejora la calidad del EPUB (no crítico)
- **extract_chmLib**: Necesario solo para archivos CHM
- **antiword**: Necesario solo para archivos RTF

### 📁 **Archivos de salida no generados**
```bash
# Verificar permisos
ls -la /ruta/salida

# Verificar espacio en disco
df -h

# Revisar log de conversión
cat conversion.log
```

### 🔍 **Problemas de codificación**
```bash
# Verificar codificación del archivo
file -i documento.txt

# Convertir a UTF-8 si es necesario
iconv -f ISO-8859-1 -t UTF-8 documento.txt > documento_utf8.txt
```

## 📊 Logging y Monitoreo

### 📝 **Archivo de Log**

El motor genera un archivo `conversion.log` con información detallada:

```bash
# Ver log completo
cat conversion.log

# Ver solo errores
grep "ERROR" conversion.log

# Ver solo conversiones exitosas
grep "SUCCESS" conversion.log

# Seguir log en tiempo real
tail -f conversion.log
```

### 🔍 **Niveles de Log**

- **INFO**: Información general del proceso
- **WARNING**: Advertencias no críticas
- **ERROR**: Errores que impiden la conversión
- **SUCCESS**: Conversiones exitosas

## 🔄 Actualizaciones y Mantenimiento

### 🔍 **Verificar Dependencias**
```bash
# Verificar estado de herramientas
python3 doc_to_epub.py --check-deps

# Reinstalar dependencias
sudo bash install.sh
```

### 🧹 **Limpieza de Archivos Temporales**
```bash
# Eliminar archivos temporales
rm -rf /tmp/epub_converter_*

# Limpiar logs antiguos
find . -name "*.log" -mtime +30 -delete
```

### 📦 **Actualizar el Motor**
```bash
# Actualizar desde repositorio
git pull origin main

# Reinstalar dependencias si es necesario
sudo bash install.sh
```

## 🧪 Testing y Validación

### ✅ **Verificar Conversión**
```bash
# Test básico
python3 doc_to_epub.py test_documento.docx

# Test con diferentes formatos
python3 doc_to_epub.py test.txt
python3 doc_to_epub.py test.html
python3 doc_to_epub.py test.rtf
```

### 🔍 **Validar EPUB Generado**
```bash
# Verificar estructura del EPUB
unzip -l libro.epub

# Validar con herramienta especializada
epubcheck libro.epub
```

## 📄 Licencia

Este proyecto está licenciado bajo **GPLv3** - GNU General Public License v3.0.

## 🤝 Contribuciones

¡Las contribuciones son bienvenidas! Por favor:

1. **Fork** el repositorio
2. **Crea** una rama para tu feature
3. **Commit** tus cambios
4. **Push** a la rama
5. **Abre** un Pull Request

## 📞 Soporte

Si encuentras problemas:

1. **Revisa** el archivo `conversion.log`
2. **Verifica** que las dependencias estén instaladas
3. **Consulta** la sección de solución de problemas
4. **Abre** un issue en el repositorio

---

**🎯 ¡Motor de conversión robusto y eficiente para todos tus documentos!**
