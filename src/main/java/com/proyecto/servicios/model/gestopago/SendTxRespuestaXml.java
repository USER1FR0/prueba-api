package com.proyecto.servicios.model.gestopago;

import lombok.Getter;
import lombok.Setter;
import org.w3c.dom.Document;
import org.w3c.dom.Element;
import org.w3c.dom.Node;
import org.w3c.dom.NodeList;

import javax.xml.parsers.DocumentBuilderFactory;
import java.io.ByteArrayInputStream;
import java.nio.charset.StandardCharsets;

/**
 * Respuesta de sendTx.do / confirmTx.do de GestoPago.
 *
 * GestoPago responde con raiz &lt;RESPONSE&gt; y el detalle anidado en &lt;MENSAJE&gt;:
 * <pre>
 * &lt;RESPONSE&gt;
 *   &lt;NUM_AUTORIZACION&gt;-1&lt;/NUM_AUTORIZACION&gt;
 *   &lt;MENSAJE&gt;&lt;CODIGO&gt;55&lt;/CODIGO&gt;&lt;TEXTO&gt;...&lt;/TEXTO&gt;&lt;ID_TX&gt;-1&lt;/ID_TX&gt;&lt;/MENSAJE&gt;
 * &lt;/RESPONSE&gt;
 * </pre>
 * Algunos entornos devuelven raiz &lt;AUTORIZACION&gt; con los campos planos
 * (CODIGO_MENSAJE, MENSAJE como texto). El parser tolera ambos: busca cada dato
 * por nombre de etiqueta sin importar la estructura. NUNCA lanza excepciones;
 * si el XML es ilegible devuelve null para que la capa de negocio concilie.
 *
 * APROBADA solo si NUM_AUTORIZACION es un entero positivo.
 */
@Getter
@Setter
public class SendTxRespuestaXml {

    private String numAutorizacion;
    private String codigoMensaje;
    private String mensaje;
    private String idTx;

    public String codigo() {
        return codigoMensaje != null ? codigoMensaje.trim() : null;
    }

    public String texto() {
        return mensaje != null ? mensaje.trim() : null;
    }

    public String autorizacion() {
        return numAutorizacion != null ? numAutorizacion.trim() : null;
    }

    public String idTransaccion() {
        return idTx != null && !idTx.isBlank() ? idTx.trim() : null;
    }

    /** true solo si hay un numero de autorizacion positivo (operacion aplicada). */
    public boolean aprobada() {
        try {
            return numAutorizacion != null && Long.parseLong(numAutorizacion.trim()) > 0;
        } catch (NumberFormatException e) {
            return false;
        }
    }

    /**
     * Parseo tolerante. Devuelve null si el cuerpo no es un XML legible de GestoPago.
     */
    public static SendTxRespuestaXml parse(String xml) {
        if (xml == null || xml.isBlank()) {
            return null;
        }
        try {
            DocumentBuilderFactory f = DocumentBuilderFactory.newInstance();
            f.setFeature("http://apache.org/xml/features/disallow-doctype-decl", true);
            f.setExpandEntityReferences(false);
            Document doc = f.newDocumentBuilder()
                    .parse(new ByteArrayInputStream(xml.getBytes(StandardCharsets.UTF_8)));

            String raiz = doc.getDocumentElement() != null
                    ? doc.getDocumentElement().getNodeName() : "";
            if (!"RESPONSE".equalsIgnoreCase(raiz) && !"AUTORIZACION".equalsIgnoreCase(raiz)) {
                return null;
            }

            SendTxRespuestaXml r = new SendTxRespuestaXml();
            r.numAutorizacion = texto(doc, "NUM_AUTORIZACION");
            r.idTx = texto(doc, "ID_TX");

            // codigo: <CODIGO> (RESPONSE) o <CODIGO_MENSAJE> (AUTORIZACION plano)
            String cod = texto(doc, "CODIGO");
            if (cod == null) cod = texto(doc, "CODIGO_MENSAJE");
            r.codigoMensaje = cod;

            // texto: <TEXTO> (anidado) o el texto de <MENSAJE> cuando es plano
            String msg = texto(doc, "TEXTO");
            if (msg == null) msg = textoDirecto(doc, "MENSAJE");
            r.mensaje = msg;

            return r;
        } catch (Exception ex) {
            return null;
        }
    }

    /** Primer elemento con ese nombre, su texto (recursivo). */
    private static String texto(Document doc, String tag) {
        NodeList nl = doc.getElementsByTagName(tag);
        if (nl.getLength() == 0) return null;
        String t = nl.item(0).getTextContent();
        return (t == null || t.isBlank()) ? null : t.trim();
    }

    /** Texto directo de un elemento (ignora hijos-elemento); para &lt;MENSAJE&gt; plano. */
    private static String textoDirecto(Document doc, String tag) {
        NodeList nl = doc.getElementsByTagName(tag);
        if (nl.getLength() == 0) return null;
        Element el = (Element) nl.item(0);
        // si tiene hijos-elemento (CODIGO/TEXTO), no es texto plano
        NodeList hijos = el.getChildNodes();
        StringBuilder sb = new StringBuilder();
        boolean tieneElementos = false;
        for (int i = 0; i < hijos.getLength(); i++) {
            Node h = hijos.item(i);
            if (h.getNodeType() == Node.ELEMENT_NODE) { tieneElementos = true; break; }
            if (h.getNodeType() == Node.TEXT_NODE && h.getNodeValue() != null) sb.append(h.getNodeValue());
        }
        if (tieneElementos) return null;
        String t = sb.toString().trim();
        return t.isEmpty() ? null : t;
    }
}
