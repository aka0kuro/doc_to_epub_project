#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Convertidor Multi-Formato a EPUB
Convierte archivos de Microsoft Word (.doc, .docx), TXT, CHM, HTML y RTF a formato EPUB
"""

import os
import sys
import argparse
import subprocess
from pathlib import Path
import logging
import re
import tempfile
import shutil

# Configurar logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('conversion.log'),
        logging.StreamHandler()
    ]
)

class MultiFormatToEpubConverter:
    def __init__(self):
        self.check_dependencies()
        self.supported_formats = {
            '.doc': 'doc',
            '.docx': 'docx',
            '.txt': 'markdown',
            '.md': 'markdown',
            '.html': 'html',
            '.htm': 'html',
            '.rtf': 'rtf',
            '.chm': 'chm'
        }
    
    def check_dependencies(self):
        """Verifica que las dependencias necesarias estén instaladas"""
        required_tools = ['pandoc']
        optional_tools = ['calibre', 'extract_chmLib', 'antiword']
        
        for tool in required_tools:
            try:
                subprocess.run([tool, '--version'], 
                             capture_output=True, check=True)
                logging.info(f"✓ {tool} está instalado")
            except (subprocess.CalledProcessError, FileNotFoundError):
                logging.error(f"✗ {tool} no está instalado")
                logging.error(f"Instala {tool} con: sudo apt install {tool}")
                sys.exit(1)
        
        for tool in optional_tools:
            try:
                subprocess.run([tool, '--version'], 
                             capture_output=True, check=True)
                logging.info(f"✓ {tool} está instalado")
            except (subprocess.CalledProcessError, FileNotFoundError):
                logging.warning(f"⚠ {tool} no está instalado (funcionalidad limitada)")
    
    def get_input_format(self, file_path):
        """Determina el formato de entrada basado en la extensión del archivo"""
        suffix = Path(file_path).suffix.lower()
        return self.supported_formats.get(suffix, 'markdown')
    
    def convert_txt_to_markdown(self, txt_file):
        """Convierte archivo TXT a formato Markdown mejorado"""
        try:
            with open(txt_file, 'r', encoding='utf-8') as f:
                content = f.read()
            
            # Detectar estructura básica del documento
            lines = content.split('\n')
            markdown_lines = []
            
            for i, line in enumerate(lines):
                line = line.strip()
                if not line:
                    markdown_lines.append('')
                    continue
                
                # Detectar títulos (líneas que terminan con ':')
                if line.endswith(':') and len(line) < 100:
                    if line.startswith('Capítulo') or line.startswith('Chapter'):
                        markdown_lines.append(f'## {line}')
                    elif line.startswith('Título:') or line.startswith('Title:'):
                        markdown_lines.append(f'# {line.split(":", 1)[1].strip()}')
                    elif line.startswith('Autor:') or line.startswith('Author:'):
                        markdown_lines.append(f'**{line}**')
                    else:
                        markdown_lines.append(f'### {line}')
                # Detectar listas
                elif line.startswith('- ') or line.startswith('* '):
                    markdown_lines.append(line)
                # Detectar listas numeradas
                elif re.match(r'^\d+\.\s', line):
                    markdown_lines.append(line)
                # Detectar encabezados de sección
                elif re.match(r'^[A-Z][^.!?]*$', line) and len(line) < 80:
                    markdown_lines.append(f'### {line}')
                else:
                    markdown_lines.append(line)
            
            return '\n'.join(markdown_lines)
            
        except Exception as e:
            logging.error(f"Error convirtiendo TXT a Markdown: {e}")
            return content
    
    def convert_chm_to_html(self, chm_file):
        """Convierte archivo CHM a HTML usando extract_chmLib"""
        try:
            # Crear directorio temporal para extraer CHM
            temp_dir = tempfile.mkdtemp()
            chm_name = Path(chm_file).stem
            
            # Extraer CHM usando extract_chmLib
            cmd = ['extract_chmLib', chm_file, temp_dir]
            result = subprocess.run(cmd, capture_output=True, text=True, check=True)
            
            # Buscar archivo HTML principal
            html_files = list(Path(temp_dir).rglob('*.html'))
            hhc_files = list(Path(temp_dir).rglob('*.hhc'))
            
            if html_files:
                # Usar el primer archivo HTML encontrado
                main_html = html_files[0]
                logging.info(f"Archivo HTML principal encontrado: {main_html}")
                
                # Leer contenido HTML
                with open(main_html, 'r', encoding='utf-8', errors='ignore') as f:
                    html_content = f.read()
                
                # Limpiar directorio temporal
                shutil.rmtree(temp_dir)
                
                return html_content
            else:
                logging.warning("No se encontraron archivos HTML en el CHM")
                shutil.rmtree(temp_dir)
                return None
                
        except subprocess.CalledProcessError:
            logging.warning("extract_chmLib no disponible, intentando método alternativo...")
            return self.convert_chm_alternative(chm_file)
        except Exception as e:
            logging.error(f"Error convirtiendo CHM: {e}")
            return None
    
    def convert_chm_alternative(self, chm_file):
        """Método alternativo para convertir CHM usando herramientas del sistema"""
        try:
            # Intentar usar 7zip si está disponible
            cmd = ['7z', 'x', chm_file, '-o/tmp/chm_extract']
            result = subprocess.run(cmd, capture_output=True, text=True)
            
            if result.returncode == 0:
                # Buscar archivos HTML en la extracción
                html_files = list(Path('/tmp/chm_extract').rglob('*.html'))
                if html_files:
                    with open(html_files[0], 'r', encoding='utf-8', errors='ignore') as f:
                        return f.read()
            
            logging.error("No se pudo extraer el archivo CHM")
            return None
            
        except Exception as e:
            logging.error(f"Error en método alternativo CHM: {e}")
            return None
    
    def convert_rtf_to_html(self, rtf_file):
        """Convierte archivo RTF a HTML usando pandoc"""
        try:
            # Crear archivo HTML temporal
            temp_html = tempfile.NamedTemporaryFile(mode='w', suffix='.html', delete=False)
            temp_html.close()
            
            # Convertir RTF a HTML
            cmd = ['pandoc', rtf_file, '-o', temp_html.name, '--from', 'rtf', '--to', 'html']
            result = subprocess.run(cmd, capture_output=True, text=True, check=True)
            
            # Leer HTML generado
            with open(temp_html.name, 'r', encoding='utf-8') as f:
                html_content = f.read()
            
            # Limpiar archivo temporal
            os.unlink(temp_html.name)
            
            return html_content
            
        except Exception as e:
            logging.error(f"Error convirtiendo RTF: {e}")
            return None
    
    def convert_to_epub(self, input_file, output_file=None, title=None, author=None):
        """
        Convierte un archivo a EPUB
        
        Args:
            input_file (str): Ruta del archivo de entrada
            output_file (str): Ruta del archivo de salida (opcional)
            title (str): Título del libro (opcional)
            author (str): Autor del libro (opcional)
        """
        try:
            input_path = Path(input_file)
            
            if not input_path.exists():
                raise FileNotFoundError(f"El archivo {input_file} no existe")
            
            # Determinar el archivo de salida si no se especifica
            if output_file is None:
                output_file = input_path.with_suffix('.epub')
            
            # Obtener formato de entrada
            input_format = self.get_input_format(input_file)
            logging.info(f"Formato de entrada detectado: {input_format}")
            
            # Procesar archivo según su formato
            if input_format == 'markdown' and input_path.suffix.lower() == '.txt':
                # Convertir TXT a Markdown mejorado
                markdown_content = self.convert_txt_to_markdown(input_file)
                temp_md = tempfile.NamedTemporaryFile(mode='w', suffix='.md', delete=False)
                temp_md.write(markdown_content)
                temp_md.close()
                input_file = temp_md.name
                input_format = 'markdown'
                logging.info("Archivo TXT convertido a Markdown mejorado")
            
            elif input_format == 'chm':
                # Convertir CHM a HTML
                html_content = self.convert_chm_to_html(input_file)
                if html_content:
                    temp_html = tempfile.NamedTemporaryFile(mode='w', suffix='.html', delete=False)
                    temp_html.write(html_content)
                    temp_html.close()
                    input_file = temp_html.name
                    input_format = 'html'
                    logging.info("Archivo CHM convertido a HTML")
                else:
                    raise Exception("No se pudo convertir el archivo CHM")
            
            elif input_format == 'rtf':
                # Convertir RTF a HTML
                html_content = self.convert_rtf_to_html(input_file)
                if html_content:
                    temp_html = tempfile.NamedTemporaryFile(mode='w', suffix='.html', delete=False)
                    temp_html.write(html_content)
                    temp_html.close()
                    input_file = temp_html.name
                    input_format = 'html'
                    logging.info("Archivo RTF convertido a HTML")
                else:
                    raise Exception("No se pudo convertir el archivo RTF")
            
            # Construir comando pandoc
            cmd = [
                'pandoc',
                input_file,
                '-o', str(output_file),
                '--from', input_format,
                '--to', 'epub'
            ]
            
            # Agregar metadatos si se proporcionan
            if title:
                cmd.extend(['--metadata', f'title={title}'])
            if author:
                cmd.extend(['--metadata', f'author={author}'])
            
            # Agregar opciones de EPUB
            cmd.extend([
                '--toc',
                '--number-sections'
            ])
            
            # Agregar imagen de portada si existe
            if Path('cover.jpg').exists():
                cmd.extend(['--epub-cover-image', 'cover.jpg'])
            
            logging.info(f"Convirtiendo {input_file} a {output_file}")
            logging.info(f"Comando: {' '.join(cmd)}")
            
            # Ejecutar la conversión
            result = subprocess.run(cmd, capture_output=True, text=True, check=True)
            
            if result.returncode == 0:
                logging.info(f"✓ Conversión exitosa: {output_file}")
                
                # Optimizar EPUB con Calibre si está disponible
                self.optimize_epub(output_file)
                
                # Limpiar archivos temporales
                if 'temp_md' in locals():
                    os.unlink(temp_md.name)
                if 'temp_html' in locals():
                    os.unlink(temp_html.name)
                
                return True
            else:
                logging.error(f"Error en la conversión: {result.stderr}")
                return False
                
        except subprocess.CalledProcessError as e:
            logging.error(f"Error ejecutando pandoc: {e}")
            logging.error(f"Salida de error: {e.stderr}")
            return False
        except Exception as e:
            logging.error(f"Error inesperado: {e}")
            return False
    
    def optimize_epub(self, epub_file):
        """Optimiza el EPUB usando Calibre"""
        try:
            cmd = ['ebook-convert', str(epub_file), str(epub_file)]
            result = subprocess.run(cmd, capture_output=True, text=True, check=True)
            
            if result.returncode == 0:
                logging.info(f"✓ EPUB optimizado con Calibre")
            else:
                logging.warning(f"Advertencia: No se pudo optimizar con Calibre")
                
        except (subprocess.CalledProcessError, FileNotFoundError):
            logging.warning("Calibre no disponible para optimización")
    
    def batch_convert(self, input_dir, output_dir=None):
        """
        Convierte todos los archivos soportados en un directorio
        
        Args:
            input_dir (str): Directorio de entrada
            output_dir (str): Directorio de salida (opcional)
        """
        input_path = Path(input_dir)
        
        if not input_path.exists() or not input_path.is_dir():
            logging.error(f"El directorio {input_dir} no existe o no es válido")
            return False
        
        if output_dir:
            output_path = Path(output_dir)
            output_path.mkdir(exist_ok=True)
        else:
            output_path = input_path
        
        # Buscar archivos soportados
        supported_files = []
        for ext in self.supported_formats.keys():
            supported_files.extend(input_path.glob(f'*{ext}'))
        
        if not supported_files:
            logging.warning(f"No se encontraron archivos soportados en {input_dir}")
            logging.info(f"Formatos soportados: {', '.join(self.supported_formats.keys())}")
            return False
        
        logging.info(f"Encontrados {len(supported_files)} archivos para convertir")
        
        success_count = 0
        for file_path in supported_files:
            output_file = output_path / f"{file_path.stem}.epub"
            
            if self.convert_to_epub(str(file_path), str(output_file)):
                success_count += 1
        
        logging.info(f"Conversión completada: {success_count}/{len(supported_files)} archivos exitosos")
        return success_count == len(supported_files)

def main():
    parser = argparse.ArgumentParser(
        description='Convertidor Multi-Formato a EPUB (DOC, DOCX, TXT, CHM, HTML, RTF)',
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
Formatos soportados:
  - DOC/DOCX: Archivos de Microsoft Word
  - TXT: Archivos de texto plano
  - CHM: Archivos de ayuda de Windows
  - HTML/HTM: Archivos HTML
  - RTF: Archivos de texto enriquecido

Ejemplos de uso:
  %(prog)s documento.docx                    # Convierte un archivo
  %(prog)s documento.docx -o libro.epub      # Especifica archivo de salida
  %(prog)s documento.docx -t "Mi Libro" -a "Autor"  # Con metadatos
  %(prog)s -b /ruta/entrada /ruta/salida    # Conversión por lotes
        """
    )
    
    parser.add_argument('input', nargs='?', help='Archivo o directorio de entrada')
    parser.add_argument('-o', '--output', help='Archivo de salida')
    parser.add_argument('-t', '--title', help='Título del libro')
    parser.add_argument('-a', '--author', help='Autor del libro')
    parser.add_argument('-b', '--batch', action='store_true', 
                       help='Modo conversión por lotes')
    parser.add_argument('-v', '--verbose', action='store_true', 
                       help='Modo verbose')
    parser.add_argument('-f', '--formats', action='store_true',
                       help='Mostrar formatos soportados')
    
    args = parser.parse_args()
    
    if args.verbose:
        logging.getLogger().setLevel(logging.DEBUG)
    
    if args.formats:
        converter = MultiFormatToEpubConverter()
        print("Formatos soportados:")
        for ext, format_name in converter.supported_formats.items():
            print(f"  {ext} -> {format_name}")
        return
    
    if not args.input:
        parser.print_help()
        return
    
    converter = MultiFormatToEpubConverter()
    
    if args.batch:
        # Modo conversión por lotes
        if args.output:
            success = converter.batch_convert(args.input, args.output)
        else:
            success = converter.batch_convert(args.input)
    else:
        # Conversión de archivo único
        success = converter.convert_to_epub(
            args.input, 
            args.output, 
            args.title, 
            args.author
        )
    
    if success:
        logging.info("Proceso completado exitosamente")
        sys.exit(0)
    else:
        logging.error("El proceso falló")
        sys.exit(1)

if __name__ == '__main__':
    main()
