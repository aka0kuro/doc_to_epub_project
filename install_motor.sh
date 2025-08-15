#!/bin/bash

set -e

# Colores para la salida
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Función para imprimir mensajes con colores
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[ÉXITO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[ADVERTENCIA]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Función para verificar si un comando existe
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Función para verificar si el usuario es root
check_root() {
    if [[ $EUID -eq 0 && -z "$SUDO_USER" ]]; then
        print_error "Este script no debe ejecutarse directamente como root"
        print_status "Ejecuta: sudo $0"
        exit 1
    fi
}

# Función para detectar el sistema operativo y gestor de paquetes
detect_system() {
    if [[ -f /etc/debian_version ]]; then
        SYSTEM_TYPE="debian"
        PACKAGE_MANAGER="apt"
        print_status "Sistema detectado: Debian/Ubuntu (apt)"
    elif [[ -f /etc/arch-release ]] || [[ -f /etc/garuda-release ]]; then
        SYSTEM_TYPE="arch"
        PACKAGE_MANAGER="pacman"
        print_status "Sistema detectado: Arch Linux/Garuda (pacman)"
    elif [[ -f /etc/redhat-release ]]; then
        SYSTEM_TYPE="redhat"
        PACKAGE_MANAGER="dnf"
        print_status "Sistema detectado: Red Hat/Fedora (dnf)"
    else
        SYSTEM_TYPE="unknown"
        PACKAGE_MANAGER="unknown"
        print_warning "Sistema no reconocido, intentando usar apt..."
        PACKAGE_MANAGER="apt"
    fi
}

# Función para actualizar el sistema
update_system() {
    print_status "Actualizando lista de paquetes..."
    
    case $PACKAGE_MANAGER in
        "apt")
            sudo apt update
            print_status "Actualizando paquetes del sistema..."
            sudo apt upgrade -y
            ;;
        "pacman")
            sudo pacman -Sy
            print_status "Actualizando paquetes del sistema..."
            sudo pacman -Su --noconfirm
            # Limpiar caché de paquetes
            sudo pacman -Sc --noconfirm
            ;;
        "dnf")
            sudo dnf update -y
            ;;
        *)
            print_warning "Gestor de paquetes no soportado"
            ;;
    esac
}

# Función para instalar dependencias básicas
install_basic_deps() {
    print_status "Instalando dependencias básicas..."
    
    case $PACKAGE_MANAGER in
        "apt")
            sudo apt install -y \
                python3 \
                python3-pip \
                curl \
                wget \
                unzip \
                build-essential \
                p7zip-full \
                p7zip-rar \
                git
            ;;
        "pacman")
            sudo pacman -S --noconfirm \
                python \
                python-pip \
                curl \
                wget \
                unzip \
                base-devel \
                p7zip \
                git
            ;;
        "dnf")
            sudo dnf install -y \
                python3 \
                python3-pip \
                curl \
                wget \
                unzip \
                gcc \
                p7zip \
                git
            ;;
        *)
            print_error "Gestor de paquetes no soportado"
            exit 1
            ;;
    esac
}

# Función para instalar Pandoc
install_pandoc() {
    if command_exists pandoc; then
        print_success "Pandoc ya está instalado"
        return
    fi
    
    print_status "Instalando Pandoc..."
    
    case $PACKAGE_MANAGER in
        "apt")
            # Obtener la versión más reciente de Pandoc
            PANDOC_VERSION=$(curl -s https://api.github.com/repos/jgm/pandoc/releases/latest | grep '"tag_name"' | cut -d'"' -f4)
            
            if [[ -z "$PANDOC_VERSION" ]]; then
                print_warning "No se pudo obtener la versión de Pandoc, instalando desde repositorio..."
                sudo apt install -y pandoc
            else
                print_status "Descargando Pandoc versión $PANDOC_VERSION..."
                
                # Crear directorio temporal
                TEMP_DIR=$(mktemp -d)
                cd "$TEMP_DIR"
                
                # Descargar e instalar Pandoc
                wget "https://github.com/jgm/pandoc/releases/download/${PANDOC_VERSION}/pandoc-${PANDOC_VERSION}-linux-amd64.tar.gz"
                tar -xzf "pandoc-${PANDOC_VERSION}-linux-amd64.tar.gz"
                
                # Instalar en /usr/local
                sudo cp "pandoc-${PANDOC_VERSION}/bin/pandoc" /usr/local/bin/
                sudo chmod +x /usr/local/bin/pandoc
                
                # Limpiar
                cd - > /dev/null
                rm -rf "$TEMP_DIR"
                
                print_success "Pandoc instalado exitosamente"
            fi
            ;;
        "pacman")
            sudo pacman -S --noconfirm pandoc
            ;;
        "dnf")
            sudo dnf install -y pandoc
            ;;
    esac
}

# Función para instalar Calibre
install_calibre() {
    if command_exists ebook-convert; then
        print_success "Calibre ya está instalado"
        return
    fi
    
    print_status "Instalando Calibre..."
    
    case $PACKAGE_MANAGER in
        "apt")
            # Agregar repositorio de Calibre
            sudo apt-key adv --keyserver keyserver.ubuntu.com --recv-keys 3CE1780F78DD44DF
            echo "deb https://download.calibre-ebook.com/linux/deb/ $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/calibre.list
            
            # Actualizar e instalar
            sudo apt update
            sudo apt install -y calibre
            ;;
        "pacman")
            # En Arch/Garuda, Calibre está en los repositorios oficiales
            sudo pacman -S --noconfirm calibre
            ;;
        "dnf")
            sudo dnf install -y calibre
            ;;
    esac
    
    print_success "Calibre instalado exitosamente"
}

# Función para instalar herramientas para CHM
install_chm_tools() {
    print_status "Instalando herramientas para archivos CHM..."
    
    case $PACKAGE_MANAGER in
        "apt")
            # Intentar instalar extract_chmLib
            if ! command_exists extract_chmLib; then
                print_status "Instalando extract_chmLib..."
                sudo apt install -y libchm-bin
                
                if ! command_exists extract_chmLib; then
                    print_warning "extract_chmLib no disponible en repositorios, compilando desde fuente..."
                    
                    # Compilar extract_chmLib desde fuente
                    TEMP_DIR=$(mktemp -d)
                    cd "$TEMP_DIR"
                    
                    git clone https://github.com/jedwing/CHM.git
                    cd CHM/extract_chmLib
                    make
                    sudo cp extract_chmLib /usr/local/bin/
                    sudo chmod +x /usr/local/bin/extract_chmLib
                    
                    cd - > /dev/null
                    rm -rf "$TEMP_DIR"
                    
                    print_success "extract_chmLib compilado e instalado"
                fi
            else
                print_success "extract_chmLib ya está instalado"
            fi
            
            # Instalar herramientas adicionales para CHM
            sudo apt install -y \
                chmsee \
                xchm
            ;;
        "pacman")
            # Instalar herramientas básicas
            sudo pacman -S --noconfirm \
                chmsee \
                xchm \
                p7zip
            
            # Intentar instalar extract_chmLib desde AUR
            if ! command_exists extract_chmLib; then
                print_status "Instalando extract_chmLib desde AUR..."
                
                # Verificar si yay está disponible
                if command_exists yay; then
                    yay -S --noconfirm chmlib
                    print_success "extract_chmLib instalado desde AUR"
                else
                    print_warning "yay no está disponible, compilando extract_chmLib desde fuente..."
                    
                    # Compilar extract_chmLib desde fuente
                    TEMP_DIR=$(mktemp -d)
                    cd "$TEMP_DIR"
                    
                    git clone https://github.com/jedwing/CHM.git
                    cd CHM/extract_chmLib
                    make
                    sudo cp extract_chmLib /usr/local/bin/
                    sudo chmod +x /usr/local/bin/extract_chmLib
                    
                    cd - > /dev/null
                    rm -rf "$TEMP_DIR"
                    
                    print_success "extract_chmLib compilado e instalado"
                fi
            else
                print_success "extract_chmLib ya está instalado"
            fi
            ;;
        "dnf")
            sudo dnf install -y \
                chmsee \
                xchm \
                p7zip
            ;;
    esac
}

# Función para instalar herramientas para RTF
install_rtf_tools() {
    print_status "Instalando herramientas para archivos RTF..."
    
    case $PACKAGE_MANAGER in
        "apt")
            sudo apt install -y antiword unrtf catdoc
            ;;
        "pacman")
            sudo pacman -S --noconfirm \
                antiword \
                unrtf \
                catdoc
            ;;
        "dnf")
            sudo dnf install -y \
                antiword \
                unrtf \
                catdoc
            ;;
    esac
}

# Función para instalar herramientas para HTML
install_html_tools() {
    print_status "Instalando herramientas para archivos HTML..."
    
    case $PACKAGE_MANAGER in
        "apt")
            sudo apt install -y \
                tidy \
                html2text \
                lynx
            ;;
        "pacman")
            sudo pacman -S --noconfirm \
                tidy \
                html2text \
                lynx
            ;;
        "dnf")
            sudo dnf install -y \
                tidy \
                html2text \
                lynx
            ;;
    esac
}

# Función para instalar dependencias de Python
install_python_deps() {
    print_status "Instalando dependencias de Python..."
    
    # Instalar dependencias globalmente
    case $PACKAGE_MANAGER in
        "apt")
            pip3 install --user --upgrade pip
            pip3 install --user -r requirements.txt
            ;;
        "pacman")
            pip install --user --upgrade pip
            pip install --user -r requirements.txt
            ;;
        "dnf")
            pip3 install --user --upgrade pip
            pip3 install --user -r requirements.txt
            ;;
    esac
    
    # Verificar instalación
    if [[ $? -eq 0 ]]; then
        print_success "Dependencias de Python instaladas correctamente"
        
        # Mostrar dependencias instaladas
        print_status "Dependencias instaladas:"
        case $PACKAGE_MANAGER in
            "apt"|"dnf")
                pip3 list --user | grep -E "(chardet|beautifulsoup4|lxml|click|rich)" || print_warning "Algunas dependencias no se instalaron"
                ;;
            "pacman")
                pip list --user | grep -E "(chardet|beautifulsoup4|lxml|click|rich)" || print_warning "Algunas dependencias no se instalaron"
                ;;
        esac
    else
        print_warning "Algunas dependencias opcionales no se pudieron instalar"
        print_status "El convertidor funcionará con funcionalidad básica"
    fi
    
    print_success "Dependencias de Python instaladas"
}

# Función para configurar permisos
setup_permissions() {
    print_status "Configurando permisos..."
    
    # Hacer el script ejecutable
    chmod +x doc_to_epub.py
    
    # Crear enlace simbólico en /usr/local/bin
    if [[ ! -L /usr/local/bin/doc2epub ]]; then
        sudo ln -sf "$(pwd)/doc_to_epub.py" /usr/local/bin/doc2epub
        print_success "Enlace simbólico creado: doc2epub"
    fi
    
    # Crear enlace simbólico alternativo
    if [[ ! -L /usr/local/bin/multi2epub ]]; then
        sudo ln -sf "$(pwd)/doc_to_epub.py" /usr/local/bin/multi2epub
        print_success "Enlace simbólico alternativo creado: multi2epub"
    fi
}

# Función para crear archivo de configuración
create_config() {
    print_status "Creando archivo de configuración..."
    
    cat > config.ini << EOF
[General]
# Configuración del convertidor Multi-Formato a EPUB
default_title = Documento Convertido
default_author = Autor Desconocido
output_directory = ./epub_output
log_level = INFO

[Formats]
# Formatos soportados
doc = true
docx = true
txt = true
md = true
html = true
htm = true
rtf = true
chm = true

[Pandoc]
# Opciones de Pandoc
toc = true
number_sections = true
epub_cover_image = cover.jpg

[Calibre]
# Opciones de Calibre para optimización
optimize = true
embed_fonts = true
subset_fonts = true

[CHM]
# Opciones para archivos CHM
extract_method = extract_chmLib
fallback_method = 7zip

[RTF]
# Opciones para archivos RTF
convert_method = pandoc
fallback_method = antiword
EOF
    
    print_success "Archivo de configuración creado: config.ini"
}

# Función para crear directorio de salida
create_output_dir() {
    print_status "Creando directorio de salida..."
    mkdir -p epub_output
    print_success "Directorio de salida creado: epub_output/"
}

# Función para mostrar información de uso
show_usage() {
    echo
    print_success "¡Instalación completada!"
    echo
    echo "Sistema detectado: $SYSTEM_TYPE"
    echo "Gestor de paquetes: $PACKAGE_MANAGER"
    echo
    echo "Formatos soportados:"
    echo "  ✓ DOC/DOCX - Archivos de Microsoft Word"
    echo "  ✓ TXT/MD   - Archivos de texto plano y Markdown"
    echo "  ✓ HTML/HTM - Archivos HTML"
    echo "  ✓ RTF      - Archivos de texto enriquecido"
    echo "  ✓ CHM      - Archivos de ayuda de Windows"
    echo
    echo "Uso del convertidor:"
    echo "  doc2epub documento.docx                    # Convierte un archivo"
    echo "  doc2epub documento.docx -o libro.epub      # Especifica archivo de salida"
    echo "  doc2epub documento.docx -t 'Mi Libro' -a 'Autor'  # Con metadatos"
    echo "  doc2epub -b /ruta/entrada /ruta/salida    # Conversión por lotes"
    echo "  doc2epub -f                               # Ver formatos soportados"
    echo
    echo "O usar directamente:"
    case $PACKAGE_MANAGER in
        "apt"|"dnf")
            echo "  python3 doc_to_epub.py [opciones]"
            ;;
        "pacman")
            echo "  python doc_to_epub.py [opciones]"
            ;;
    esac
    echo
    echo "Para más información:"
    echo "  doc2epub --help"
    echo
    echo "Para lanzar la interfaz gráfica:"
    echo "  ./launch_gui.sh"
    echo
}

# Función principal
main() {
    echo "=========================================="
    echo "  Instalador Unificado del Convertidor Multi-Formato a EPUB"
    echo "=========================================="
    echo
    
    # Verificar que no se ejecute como root
    check_root
    
    # Detectar el sistema operativo y gestor de paquetes
    detect_system
    
    # Verificar que el gestor de paquetes sea válido
    if [[ $PACKAGE_MANAGER == "unknown" ]]; then
        print_error "No se pudo detectar el gestor de paquetes del sistema"
        print_error "Este script solo soporta apt, pacman y dnf"
        exit 1
    fi
    
    print_status "Sistema detectado: $SYSTEM_TYPE"
    print_status "Gestor de paquetes: $PACKAGE_MANAGER"
    echo
    
    # Instalar dependencias
    update_system
    install_basic_deps
    install_pandoc
    install_calibre
    install_chm_tools
    install_rtf_tools
    install_html_tools
    install_python_deps
    
    # Configurar el sistema
    setup_permissions
    create_config
    create_output_dir
    
    # Mostrar información de uso
    show_usage
}

# Ejecutar función principal
main "$@"
