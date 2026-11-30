package com.proyecto.servicios.service.auth.impl;

import com.proyecto.servicios.exception.ProveedorNoDisponibleException;
import com.proyecto.servicios.service.auth.CorreoService;
import jakarta.mail.internet.MimeMessage;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.mail.javamail.MimeMessageHelper;
import org.springframework.stereotype.Service;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;

/** Envio de correos por SMTP (Gmail) con plantilla HTML ejecutiva. */
@Service
@Slf4j
public class CorreoServiceImpl implements CorreoService {

    private final JavaMailSender mailSender;
    private final String remitente;

    public CorreoServiceImpl(JavaMailSender mailSender,
                             @Value("${app.correo.remitente}") String remitente) {
        this.mailSender = mailSender;
        this.remitente = remitente;
    }

    @Override
    public void enviarOtp(String destino, String codigo, int vigenciaMin) {
        enviar(destino, "Tu codigo de acceso",
                "Usa este codigo para completar tu inicio de sesion:", codigo, vigenciaMin);
    }

    @Override
    public void enviarCodigoRegistro(String destino, String codigo, int vigenciaMin) {
        enviar(destino, "Verifica tu correo",
                "Gracias por registrarte. Usa este codigo para activar tu cuenta:", codigo, vigenciaMin);
    }


    @Override
    public void enviarComprobante(String destino, String producto, String servicio, String referencia,
                                  String monto, String estado, String autorizacion, String cuenta,
                                  String saldo, String fecha, String leyenda, Integer idServicio) {
        try {
            MimeMessage mensaje = mailSender.createMimeMessage();
            // MULTIPART_MODE_RELATED: el cuerpo HTML y la imagen inline van en el MISMO
            // multipart/related, asi Gmail liga el cid:prodimg y NO la muestra como adjunto.
            MimeMessageHelper helper = new MimeMessageHelper(
                    mensaje, MimeMessageHelper.MULTIPART_MODE_RELATED, StandardCharsets.UTF_8.name());
            helper.setFrom(remitente);
            helper.setTo(destino);
            helper.setSubject("Comprobante: " + (producto != null ? producto : "operacion"));
            String plano = "Comprobante GestoPago\n" + (producto != null ? producto + "\n" : "")
                    + "Monto: $" + monto + "\nEstado: " + estado + "\nReferencia: " + referencia
                    + "\nAutorizacion: " + (autorizacion == null ? "-" : autorizacion) + "\nFecha: " + fecha;
            byte[] imagen = descargarImagen(idServicio);
            boolean conImagen = imagen != null;
            helper.setText(plano, htmlComprobante(producto, servicio, referencia, monto, estado, autorizacion, cuenta, saldo, fecha, leyenda, conImagen));
            if (conImagen) {
                helper.addInline("prodimg", new ByteArrayResource(imagen), "image/png");
            }
            mailSender.send(mensaje);
            log.info("Comprobante enviado a {}", destino);
        } catch (Exception e) {
            log.error("No se pudo enviar comprobante a {}: {}", destino, e.getClass().getSimpleName());
        }
    }

    private static String htmlComprobante(String producto, String servicio, String referencia, String monto,
                                          String estado, String autorizacion, String cuenta, String saldo,
                                          String fecha, String leyenda, boolean conImagen) {
        String filas = fila("Referencia", referencia)
                + fila("Autorizacion", autorizacion == null ? "-" : autorizacion)
                + fila("Cuenta", cuenta == null ? "-" : cuenta)
                + fila("Estado", etiquetaEstado(estado))
                + fila("Fecha", fecha);
        StringBuilder notas = new StringBuilder("<div style=\"margin-top:16px;border-top:1px solid #E2E8F0;padding-top:12px\">");
        if (leyenda != null && !leyenda.isBlank()) {
            notas.append("<p style=\"color:#415A77;font-size:12px;margin:0 0 8px;line-height:1.4\">").append(leyenda).append("</p>");
        }
        notas.append("<p style=\"color:#8A97A8;font-size:11px;margin:0 0 6px;line-height:1.4\">Atencion a clientes: para dudas sobre el producto adquirido, comunicate con el proveedor del servicio.</p>");
        notas.append("<p style=\"color:#8A97A8;font-size:11px;margin:0;line-height:1.4\">Soporte GestoPago: conserva tu numero de referencia y este comprobante para cualquier aclaracion.</p>");
        notas.append("</div>");
        String prod = producto == null ? "Operacion" : producto;
        String serv = servicio == null ? "" : servicio;
        String banner = bannerProducto(prod, serv, conImagen);
        return """
            <div style="font-family:Arial,Helvetica,sans-serif;max-width:480px;margin:0 auto;background:#ffffff;border-radius:18px;overflow:hidden;border:1px solid #E2E8F0">
              <div style="background:#0D1B2A;padding:14px 26px">
                <span style="color:#ffffff;font-size:18px;font-weight:700">GestoPago</span>
              </div>
              %s
              <div style="padding:24px 26px">
                <p style="color:#8A97A8;font-size:12px;margin:0">Comprobante de operacion</p>
                <p style="color:#1E66F5;font-size:30px;font-weight:800;margin:6px 0 18px">$%s</p>
                <table style="width:100%%;border-collapse:collapse;font-size:14px">%s</table>
                %s
              </div>
            </div>
            """.formatted(banner, monto, filas, notas.toString());
    }

    private static final String IMG_BASE =
            "https://gestopago.portalventas.net/sistema/images/gestopago/servicios/";

    /** Banner estilo tarjeta: gradiente navy + logo del producto (imagen publica GestoPago) + nombre. */
    private static String bannerProducto(String producto, String servicio, boolean conImagen) {
        String ini = iniciales(servicio != null && !servicio.isBlank() ? servicio : producto);
        String caja;
        if (conImagen) {
            // imagen incrustada inline (cid), unica forma fiable de que se vea en Gmail
            caja = "<td width=\"56\" style=\"background:#ffffff;border-radius:12px;width:56px;height:56px;text-align:center;vertical-align:middle;color:#0D1B2A;font-weight:800;font-size:18px\">"
                 + "<img src=\"cid:prodimg\" alt=\"" + ini + "\" width=\"44\" height=\"44\" style=\"border-radius:8px;display:block;margin:0 auto;object-fit:contain\"></td>";
        } else {
            caja = "<td width=\"56\" style=\"background:#ffffff;border-radius:12px;width:56px;height:56px;text-align:center;vertical-align:middle;color:#0D1B2A;font-weight:800;font-size:18px\">" + ini + "</td>";
        }
        return "<table style=\"width:100%;border-collapse:separate;background:#1B263B;background:linear-gradient(135deg,#0D1B2A,#1B263B)\"><tr>"
             + "<td style=\"padding:18px 22px\"><table><tr>"
             + caja
             + "<td style=\"padding-left:14px;vertical-align:middle\">"
             + "<div style=\"color:#ffffff;font-size:16px;font-weight:700;line-height:1.2\">" + escapar(producto) + "</div>"
             + "<div style=\"color:#9FB3C8;font-size:12px;margin-top:2px\">" + escapar(servicio) + "</div>"
             + "</td></tr></table></td></tr></table>";
    }

    /** Baja el PNG del producto desde GestoPago (server-side). null si no existe o falla. */
    private static byte[] descargarImagen(Integer idServicio) {
        if (idServicio == null) return null;
        try {
            HttpClient cli = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
            HttpRequest req = HttpRequest.newBuilder()
                    .uri(URI.create(IMG_BASE + idServicio + ".png"))
                    .timeout(Duration.ofSeconds(6)).GET().build();
            HttpResponse<byte[]> resp = cli.send(req, HttpResponse.BodyHandlers.ofByteArray());
            if (resp.statusCode() == 200 && resp.body() != null && resp.body().length > 100) {
                return resp.body();
            }
        } catch (Exception ignore) {
        }
        return null;
    }

    private static String iniciales(String s) {
        if (s == null || s.isBlank()) return "GP";
        String[] p = s.trim().split("\\s+");
        String a = p[0].substring(0, 1);
        String b = p.length > 1 ? p[1].substring(0, 1) : (p[0].length() > 1 ? p[0].substring(1, 2) : "");
        return (a + b).toUpperCase();
    }

    private static String escapar(String s) {
        if (s == null) return "";
        return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;");
    }


    @Override
    public void enviarAbono(String destino, String numeroCuenta, String monto, String saldoNuevo) {
        try {
            MimeMessage mensaje = mailSender.createMimeMessage();
            MimeMessageHelper helper = new MimeMessageHelper(mensaje, true, StandardCharsets.UTF_8.name());
            helper.setFrom(remitente);
            helper.setTo(destino);
            helper.setSubject("Abono exitoso a tu cuenta");
            String plano = "Abono exitoso\nCuenta: " + numeroCuenta + "\nMonto abonado: $" + monto
                    + "\nSaldo actual: $" + saldoNuevo;
            helper.setText(plano, htmlAbono(numeroCuenta, monto, saldoNuevo));
            mailSender.send(mensaje);
            log.info("Aviso de abono enviado a {}", destino);
        } catch (Exception e) {
            log.error("No se pudo enviar aviso de abono a {}: {}", destino, e.getClass().getSimpleName());
        }
    }

    private static String htmlAbono(String numeroCuenta, String monto, String saldoNuevo) {
        return """
            <div style="font-family:Arial,Helvetica,sans-serif;max-width:480px;margin:0 auto;background:#ffffff;border-radius:18px;overflow:hidden;border:1px solid #E2E8F0">
              <div style="background:#0D1B2A;padding:20px 26px">
                <span style="color:#ffffff;font-size:19px;font-weight:700">GestoPago</span>
              </div>
              <div style="padding:26px">
                <div style="background:#1FA463;border-radius:14px;padding:18px;text-align:center;margin-bottom:18px">
                  <p style="color:#ffffff;font-size:13px;margin:0 0 4px">Abono exitoso a tu cuenta</p>
                  <p style="color:#ffffff;font-size:30px;font-weight:800;margin:0">+$%s</p>
                </div>
                <table style="width:100%%;border-collapse:collapse;font-size:14px">
                  %s
                  %s
                </table>
                <p style="color:#8A97A8;font-size:11px;margin:18px 0 0">Si no reconoces este movimiento, contacta a tu ejecutivo.</p>
              </div>
            </div>
            """.formatted(monto, fila("Cuenta", numeroCuenta), fila("Saldo actual", "$" + saldoNuevo));
    }

    private static String fila(String k, String v) {
        return "<tr><td style=\"color:#8A97A8;padding:6px 0\">" + k
                + "</td><td style=\"text-align:right;font-weight:600;color:#0D1B2A\">"
                + (v == null ? "-" : v) + "</td></tr>";
    }

    private static String etiquetaEstado(String estado) {
        if (estado == null) return "-";
        switch (estado) {
            case "APLICADA": return "Exitosa";
            case "EN_CONFIRMACION": return "En confirmacion";
            case "RECHAZADA": return "Rechazada";
            case "NO_ENVIADA": return "No enviada";
            case "PENDIENTE": return "En proceso";
            default: return estado;
        }
    }

    private void enviar(String destino, String asunto, String intro, String codigo, int vigenciaMin) {
        try {
            MimeMessage mensaje = mailSender.createMimeMessage();
            MimeMessageHelper helper = new MimeMessageHelper(mensaje, true, StandardCharsets.UTF_8.name());
            helper.setFrom(remitente);
            helper.setTo(destino);
            helper.setSubject(asunto); // sin el codigo, para que no aparezca en la vista previa
            helper.setText(plano(intro, codigo, vigenciaMin), html(asunto, intro, codigo, vigenciaMin));
            mailSender.send(mensaje);
            log.info("Correo '{}' enviado a {}", asunto, destino);
        } catch (Exception e) {
            log.error("No se pudo enviar correo a {}: {}", destino, e.getClass().getSimpleName());
            throw new ProveedorNoDisponibleException("No fue posible enviar el correo. Intenta mas tarde.");
        }
    }

    private static String plano(String intro, String codigo, int vigenciaMin) {
        return intro + "\n\n" + codigo + "\n\nVence en " + vigenciaMin
                + " minutos y es de un solo uso. Si no fuiste tu, ignora este correo.";
    }

    private static String html(String titulo, String intro, String codigo, int vigenciaMin) {
        return """
            <div style="font-family:Arial,Helvetica,sans-serif;max-width:480px;margin:0 auto;background:#ffffff;border-radius:16px;overflow:hidden;border:1px solid #E2E8F0">
              <div style="background:#0D1B2A;padding:22px 28px">
                <span style="color:#ffffff;font-size:20px;font-weight:700;letter-spacing:0.5px">GestoPago</span>
              </div>
              <div style="padding:28px">
                <h2 style="color:#0D1B2A;margin:0 0 8px;font-size:20px">%s</h2>
                <p style="color:#415A77;margin:0 0 22px;font-size:15px">%s</p>
                <div style="background:#EDF1F7;border-radius:12px;text-align:center;padding:18px;margin-bottom:22px">
                  <span style="font-size:34px;font-weight:800;letter-spacing:10px;color:#1E66F5">%s</span>
                </div>
                <p style="color:#8A97A8;font-size:13px;margin:0">Vence en %d minutos y es de un solo uso. Nunca te pediremos este codigo por telefono. Si no fuiste tu, ignora este correo.</p>
              </div>
              <div style="background:#F2F5F9;padding:14px 28px;text-align:center">
                <span style="color:#8A97A8;font-size:12px">GestoPago · Seguridad de tu cuenta</span>
              </div>
            </div>
            """.formatted(titulo, intro, codigo, vigenciaMin);
    }
}
